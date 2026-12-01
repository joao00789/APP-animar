package com.atelie.studio.feature.editor.canvas

import android.content.Context
import android.graphics.*
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.ScaleGestureDetector
import android.view.View
import com.atelie.studio.core.model.*
import com.atelie.studio.engine.brush.BrushEngine
import com.atelie.studio.engine.brush.BrushPoint
import com.atelie.studio.engine.color.ColorMath
import com.atelie.studio.engine.drawing.*
import com.atelie.studio.engine.fill.FillEngine
import com.atelie.studio.engine.fill.FillOptions
import com.atelie.studio.feature.editor.state.EditorState
import kotlin.math.*

class DrawingView @JvmOverloads constructor(context: Context, attrs: AttributeSet? = null) : View(context, attrs) {
    private var state: EditorState? = null
    private var boundProjectId: String? = null

    private val viewport = Viewport()
    private val stabilizer = StrokeStabilizer()

    lateinit var store: LayerBitmapStore; private set
    private lateinit var composite: Bitmap
    private lateinit var compositeCanvas: Canvas
    private lateinit var compositor: LayerCompositor
    private var strokeBitmap: Bitmap? = null
    private var strokeCanvas: Canvas? = null
    private var checkerPaint: Paint? = null

    private data class UndoPatch(val frameId: String, val layerId: String, val rect: Rect, val before: IntArray, val after: IntArray)
    private val undoStack = ArrayDeque<UndoPatch>()
    private val redoStack = ArrayDeque<UndoPatch>()
    private val maxUndo = 12

    private var activePointerId = -1
    private var isDrawing = false
    private var lastPoint: CanvasPoint? = null
    private var strokeRect: RectF? = null
    private var strokeIsEraser = false
    private var hasFit = false
    private var lastMidX = 0f; private var lastMidY = 0f

    private val bitmapPaint = Paint(Paint.FILTER_BITMAP_FLAG)
    private val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 2f; color = 0x444A5563 }
    private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeCap = Paint.Cap.ROUND; strokeJoin = Paint.Join.ROUND }
    private val eraserCommitPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_OUT) }
    private val onionPaint = Paint(Paint.FILTER_BITMAP_FLAG)

    private val scaleDetector = ScaleGestureDetector(context, object : ScaleGestureDetector.SimpleOnScaleGestureListener() {
        override fun onScale(detector: ScaleGestureDetector): Boolean {
            viewport.zoomAt(detector.scaleFactor, detector.focusX, detector.focusY); invalidate(); return true
        }
    })

    fun bind(editorState: EditorState) {
        val p = editorState.project
        if (boundProjectId != p.id || !::store.isInitialized) {
            boundProjectId = p.id
            state = editorState
            if (::store.isInitialized) store.recycle()
            store = LayerBitmapStore(p.width, p.height)
            store.ensureProject(p)
            composite = Bitmap.createBitmap(p.width, p.height, Bitmap.Config.ARGB_8888)
            compositeCanvas = Canvas(composite)
            compositor = LayerCompositor(p.width, p.height)
            undoStack.clear(); redoStack.clear()
            hasFit = false
            checkerPaint = null
            post { if (!hasFit) { fitCanvas(); hasFit = true; invalidate() } }
            syncHistoryState()
        } else {
            state = editorState
        }
    }

    fun consumeCommands(undoTick: Int, redoTick: Int, clearTick: Int) {
        val st = state ?: return
        var changed = false
        if (undoTick != st.undoTickConsumed) { st.undoTickConsumed = undoTick; if (undoTick > 0) { undo(); changed = true } }
        if (redoTick != st.redoTickConsumed) { st.redoTickConsumed = redoTick; if (redoTick > 0) { redo(); changed = true } }
        if (clearTick != st.clearTickConsumed) { st.clearTickConsumed = clearTick; if (clearTick > 0) { clearLayer(); changed = true } }
        if (changed) { renderComposite(); invalidate() }
    }

    fun renderComposite() {
        val st = state ?: return
        if (!::composite.isInitialized) return
        val frameId = st.project.frames.getOrNull(st.currentFrameIndex)?.id ?: return
        compositor.composite(st.project, store, frameId, composite)
    }

    fun currentFrameId(): String? = state?.project?.frames?.getOrNull(state!!.currentFrameIndex)?.id

    fun exportComposite(frameIndex: Int): Bitmap? {
        val st = state ?: return null
        val frame = st.project.frames.getOrNull(frameIndex) ?: return null
        val out = Bitmap.createBitmap(st.project.width, st.project.height, Bitmap.Config.ARGB_8888)
        compositor.composite(st.project, store, frame.id, out)
        return out
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        viewport.width = w.toFloat(); viewport.height = h.toFloat()
        if (oldw == 0 && oldh == 0) { fitCanvas(); hasFit = true }
    }

    private fun fitCanvas() {
        if (!::store.isInitialized || width <= 0 || height <= 0) return
        viewport.width = width.toFloat(); viewport.height = height.toFloat()
        val pad = dp(28f)
        val sx = (viewport.width - pad * 2f) / store.width
        val sy = (viewport.height - pad * 2f) / store.height
        val scale = min(sx, sy).coerceIn(0.1f, 8f)
        viewport.reset(); viewport.width = width.toFloat(); viewport.height = height.toFloat()
        viewport.zoomAt(scale, viewport.width / 2f, viewport.height / 2f)
    }

    private fun canvasRect(): RectF {
        val left = (viewport.width - store.width) / 2f
        val top = (viewport.height - store.height) / 2f
        return RectF(left, top, left + store.width, top + store.height)
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        canvas.drawColor(0xFF14181D.toInt())
        if (!::store.isInitialized) return
        renderComposite()

        canvas.save()
        canvas.translate(viewport.offsetX, viewport.offsetY)
        canvas.translate(viewport.width / 2f, viewport.height / 2f)
        canvas.rotate(viewport.rotationDegrees)
        canvas.scale(viewport.scale, viewport.scale)
        canvas.translate(-viewport.width / 2f, -viewport.height / 2f)

        val dst = canvasRect()
        drawChecker(canvas, dst)

        drawOnion(canvas, dst)
        val stroke = strokeBitmap
        if (stroke != null && !strokeIsEraser) {
            canvas.drawBitmap(composite, null, dst, bitmapPaint)
            canvas.drawBitmap(stroke, null, dst, bitmapPaint)
        } else if (stroke != null) {
            val sc = canvas.saveLayer(dst, null)
            canvas.drawBitmap(composite, null, dst, bitmapPaint)
            canvas.drawBitmap(stroke, null, dst, eraserCommitPaint)
            canvas.restoreToCount(sc)
        } else {
            canvas.drawBitmap(composite, null, dst, bitmapPaint)
        }
        canvas.drawRect(dst, borderPaint)
        canvas.restore()
    }

    private fun drawOnion(canvas: Canvas, dst: RectF) {
        val st = state ?: return
        if (!st.onionEnabled || st.isPlaying) return
        val cur = st.currentFrameIndex
        val frames = st.project.frames
        fun drawFrame(idx: Int, alpha: Float) {
            val f = frames.getOrNull(idx) ?: return
            val tmp = Bitmap.createBitmap(store.width, store.height, Bitmap.Config.ARGB_8888)
            compositor.composite(st.project, store, f.id, tmp)
            onionPaint.alpha = (alpha * 255).toInt().coerceIn(0, 120)
            canvas.drawBitmap(tmp, null, dst, onionPaint)
            tmp.recycle()
        }
        for (i in st.onionBefore downTo 1) drawFrame(cur - i, st.onionOpacity / i)
        for (i in st.onionAfter downTo 1) drawFrame(cur + i, st.onionOpacity / i)
        onionPaint.alpha = 255
    }

    private fun drawChecker(canvas: Canvas, dst: RectF) {
        if (checkerPaint == null) {
            val size = max(8, dp(12f).toInt())
            val b = Bitmap.createBitmap(size * 2, size * 2, Bitmap.Config.ARGB_8888)
            val c = Canvas(b)
            val p1 = Paint().apply { color = 0xFFFFFFFF.toInt() }
            val p2 = Paint().apply { color = 0xFFDDE2E8.toInt() }
            c.drawRect(0f, 0f, size.toFloat(), size.toFloat(), p1)
            c.drawRect(size.toFloat(), 0f, size * 2f, size.toFloat(), p2)
            c.drawRect(0f, size.toFloat(), size.toFloat(), size * 2f, p2)
            c.drawRect(size.toFloat(), size.toFloat(), size * 2f, size * 2f, p1)
            checkerPaint = Paint().apply { shader = BitmapShader(b, Shader.TileMode.REPEAT, Shader.TileMode.REPEAT) }
        }
        canvas.save(); canvas.clipRect(dst); canvas.drawRect(dst, checkerPaint!!); canvas.restore()
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val st = state ?: return false
        scaleDetector.onTouchEvent(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                if (event.pointerCount == 1) { activePointerId = event.getPointerId(0); beginStrokeOrTool(event, 0, st) }
                return true
            }
            MotionEvent.ACTION_POINTER_DOWN -> {
                if (isDrawing) cancelStroke()
                activePointerId = -1
                if (event.pointerCount >= 2) { lastMidX = (event.getX(0)+event.getX(1))/2f; lastMidY = (event.getY(0)+event.getY(1))/2f }
                return true
            }
            MotionEvent.ACTION_MOVE -> {
                if (event.pointerCount >= 2) {
                    val midX = (event.getX(0)+event.getX(1))/2f; val midY = (event.getY(0)+event.getY(1))/2f
                    if (!scaleDetector.isInProgress) { viewport.panBy(midX-lastMidX, midY-lastMidY); invalidate() }
                    lastMidX = midX; lastMidY = midY; return true
                }
                val pIdx = event.findPointerIndex(activePointerId)
                if (pIdx >= 0 && isDrawing && !scaleDetector.isInProgress) {
                    for (h in 0 until event.historySize) appendStroke(event.getHistoricalX(pIdx,h), event.getHistoricalY(pIdx,h), event.getHistoricalPressure(pIdx,h), st)
                    appendStroke(event.getX(pIdx), event.getY(pIdx), event.getPressure(pIdx), st)
                    invalidate()
                }
                return true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP, MotionEvent.ACTION_CANCEL -> {
                if (event.pointerCount > 1) return true
                if (event.getPointerId(event.actionIndex) == activePointerId) {
                    finishStroke(event.actionMasked == MotionEvent.ACTION_CANCEL)
                    activePointerId = -1
                }
                return true
            }
        }
        return super.onTouchEvent(event)
    }

    private fun toCanvas(x: Float, y: Float): CanvasPoint {
        val vp = viewport.screenToCanvas(ScreenPoint(x, y))
        val left = (viewport.width - store.width) / 2f
        val top = (viewport.height - store.height) / 2f
        return CanvasPoint(vp.x - left, vp.y - top)
    }

    private fun beginStrokeOrTool(event: MotionEvent, idx: Int, st: EditorState) {
        val cp = toCanvas(event.getX(idx), event.getY(idx))
        if (st.tool == Tool.BUCKET) { performBucket(cp, st); return }
        if (st.tool == Tool.EYEDROPPER) { performEyedrop(cp, st); return }
        if (st.tool != Tool.BRUSH && st.tool != Tool.ERASER) return
        val layer = st.activeLayer() ?: return
        if (layer.locked) return
        stabilizer.setStrength(st.brushSettings.smoothing.coerceIn(0f, 0.95f)); stabilizer.reset()
        isDrawing = true
        strokeIsEraser = st.tool == Tool.ERASER
        strokeBitmap = Bitmap.createBitmap(store.width, store.height, Bitmap.Config.ARGB_8888)
        strokeCanvas = Canvas(strokeBitmap!!)
        strokeRect = null
        val p = event.getPressure(idx).coerceIn(0.05f, 1f)
        val fp = stabilizer.filter(StrokePoint(cp.x, cp.y, p))
        lastPoint = CanvasPoint(fp.x, fp.y)
        drawSegment(CanvasPoint(fp.x, fp.y), CanvasPoint(fp.x + 0.01f, fp.y), p, st)
    }

    private fun appendStroke(x: Float, y: Float, pressure: Float, st: EditorState) {
        if (!isDrawing) return
        val cp = toCanvas(x, y)
        val p = pressure.coerceIn(0.05f, 1f)
        val raw = StrokePoint(cp.x, cp.y, p)
        if (!stabilizer.shouldSample(raw, 0.4f)) return
        val fp = stabilizer.filter(raw)
        val from = lastPoint ?: CanvasPoint(fp.x, fp.y)
        val to = CanvasPoint(fp.x, fp.y)
        drawSegment(from, to, fp.pressure, st)
        lastPoint = to
    }

    private fun drawSegment(from: CanvasPoint, to: CanvasPoint, pressure: Float, st: EditorState) {
        val c = strokeCanvas ?: return
        val isEraser = st.tool == Tool.ERASER
        val settings = if (isEraser) st.brushSettings.copy(size = st.eraserSize, opacity = st.eraserOpacity, hardness = st.eraserHardness, flow = 1f, spacing = 0.08f, scatter = 0f, jitter = 0f)
        else st.brushSettings
        val paint = strokePaint
        paint.xfermode = null
        paint.color = if (isEraser) 0xFFFFFFFF.toInt() else (st.activeColor and 0xFFFFFFFF).toInt()
        val alphaBase = (BrushEngine.effectiveAlpha(settings, pressure) * 255f).toInt().coerceIn(1, 255)
        paint.alpha = when {
            isEraser && st.eraserMode == EraserMode.SKETCH -> (alphaBase * 0.28f).toInt().coerceAtLeast(8)
            isEraser && st.eraserMode == EraserMode.SOFT -> (alphaBase * 0.65f).toInt().coerceAtLeast(12)
            else -> alphaBase
        }
        paint.strokeWidth = max(1f, BrushEngine.effectiveSize(settings, pressure))
        c.drawLine(from.x, from.y, to.x, to.y, paint)

        if (settings.spacing >= 0.2f || settings.scatter > 0f) {
            val stamps = BrushEngine.stampsBetween(BrushPoint(from.x, from.y, pressure), BrushPoint(to.x, to.y, pressure), settings)
            for (s in stamps) { paint.alpha = (s.alpha * 255f).toInt().coerceIn(1,255); c.drawCircle(s.x, s.y, max(0.5f,s.radius), paint) }
        }
        val pad = paint.strokeWidth / 2f + 2f
        val r = RectF(min(from.x,to.x)-pad, min(from.y,to.y)-pad, max(from.x,to.x)+pad, max(from.y,to.y)+pad)
        strokeRect = strokeRect?.apply { union(r) } ?: r
    }

    private fun performBucket(cp: CanvasPoint, st: EditorState) {
        val frameId = currentFrameId() ?: return
        val layer = st.activeLayer() ?: return
        if (layer.locked) return
        val x = cp.x.toInt(); val y = cp.y.toInt()
        if (x !in 0 until store.width || y !in 0 until store.height) return
        val bmp = store.get(frameId, layer.id)
        val pixels = IntArray(store.width * store.height)
        bmp.getPixels(pixels, 0, store.width, 0, 0, store.width, store.height)
        val before = pixels.copyOf()
        val result = FillEngine.fillMask(pixels, store.width, store.height, x, y, FillOptions(tolerance = st.bucketTolerance, gapClosing = st.bucketGapClosing, grow = st.bucketExpand))
        if (result.pixelCount == 0) return
        FillEngine.applySolid(pixels, result.mask, (st.activeColor and 0xFFFFFFFF).toInt(), st.activeAlpha)
        bmp.setPixels(pixels, 0, store.width, 0, 0, store.width, store.height)
        val rect = Rect(0,0,store.width,store.height)
        pushUndo(UndoPatch(frameId, layer.id, rect, before, pixels.copyOf()))
        renderComposite(); invalidate(); syncHistoryState()
    }

    private fun performEyedrop(cp: CanvasPoint, st: EditorState) {
        val x = cp.x.toInt(); val y = cp.y.toInt()
        if (x !in 0 until store.width || y !in 0 until store.height) return
        renderComposite()
        val c = composite.getPixel(x, y)
        if ((c ushr 24) != 0) st.pickColor(c.toLong() and 0xFFFFFFFFL)
        st.tool = Tool.BRUSH
    }

    private fun finishStroke(cancel: Boolean) {
        if (!isDrawing) return
        isDrawing = false
        val sBmp = strokeBitmap; val rectF = strokeRect; val wasEraser = strokeIsEraser
        recycleStroke()
        if (cancel || sBmp == null || rectF == null) { sBmp?.recycle(); return }
        val st = state ?: return
        val frameId = currentFrameId() ?: return
        val layer = st.activeLayer() ?: return
        val rect = Rect(floor(rectF.left).toInt().coerceIn(0,store.width-1), floor(rectF.top).toInt().coerceIn(0,store.height-1), ceil(rectF.right).toInt().coerceIn(1,store.width), ceil(rectF.bottom).toInt().coerceIn(1,store.height))
        if (rect.width() <= 0 || rect.height() <= 0) { sBmp.recycle(); return }
        val bmp = store.get(frameId, layer.id)
        val before = IntArray(rect.width()*rect.height())
        bmp.getPixels(before, 0, rect.width(), rect.left, rect.top, rect.width(), rect.height())
        val lc = Canvas(bmp)
        if (wasEraser) lc.drawBitmap(sBmp, 0f, 0f, eraserCommitPaint) else lc.drawBitmap(sBmp, 0f, 0f, bitmapPaint)
        sBmp.recycle()
        val after = IntArray(rect.width()*rect.height())
        bmp.getPixels(after, 0, rect.width(), rect.left, rect.top, rect.width(), rect.height())
        pushUndo(UndoPatch(frameId, layer.id, rect, before, after))
        renderComposite(); syncHistoryState(); invalidate()
    }

    private fun cancelStroke() { isDrawing = false; recycleStroke(); invalidate() }
    private fun recycleStroke() { strokeCanvas = null; strokeBitmap?.recycle(); strokeBitmap = null; strokeRect = null; lastPoint = null; strokeIsEraser = false }

    private fun pushUndo(patch: UndoPatch) {
        val px = patch.rect.width().toLong() * patch.rect.height()
        if (px > store.width.toLong() * store.height / 2) { undoStack.clear(); redoStack.clear() }
        undoStack.addLast(patch); redoStack.clear()
        while (undoStack.size > maxUndo) undoStack.removeFirst()
        trimUndoMemory()
    }
    private fun trimUndoMemory() {
        var total = 0L; val keep = ArrayDeque<UndoPatch>()
        for (i in undoStack.indices.reversed()) {
            val p = undoStack.elementAt(i); val px = p.rect.width().toLong()*p.rect.height()
            if (total + px*2L > 20_000_000L && keep.isNotEmpty()) break
            total += px*2L; keep.addFirst(p)
        }
        if (keep.size != undoStack.size) { undoStack.clear(); undoStack.addAll(keep) }
    }
    private fun applyPatch(p: UndoPatch, pixels: IntArray) { store.get(p.frameId, p.layerId).setPixels(pixels, 0, p.rect.width(), p.rect.left, p.rect.top, p.rect.width(), p.rect.height()) }
    private fun undo() { val p = undoStack.removeLastOrNull() ?: return; applyPatch(p,p.before); redoStack.addLast(p); syncHistoryState() }
    private fun redo() { val p = redoStack.removeLastOrNull() ?: return; applyPatch(p,p.after); undoStack.addLast(p); syncHistoryState() }
    private fun clearLayer() {
        val st = state ?: return; val frameId = currentFrameId() ?: return; val layer = st.activeLayer() ?: return
        val bmp = store.get(frameId, layer.id); val rect = Rect(0,0,store.width,store.height)
        val before = IntArray(store.width*store.height); bmp.getPixels(before,0,store.width,0,0,store.width,store.height)
        bmp.eraseColor(Color.TRANSPARENT); val after = IntArray(store.width*store.height)
        pushUndo(UndoPatch(frameId, layer.id, rect, before, after)); syncHistoryState()
    }
    private fun syncHistoryState() { state?.canUndo = undoStack.isNotEmpty(); state?.canRedo = redoStack.isNotEmpty() }
    private fun dp(v: Float): Float = v * resources.displayMetrics.density
}
