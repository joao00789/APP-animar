package com.atelie.studio.feature.editor.canvas

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import com.atelie.studio.core.model.BlendMode
import com.atelie.studio.core.model.Frame
import com.atelie.studio.core.model.Layer
import com.atelie.studio.core.model.Project
import com.atelie.studio.engine.layer.BlendMath

class DocumentRenderer(private val project: Project) {
    val width = project.width
    val height = project.height
    val layers = mutableMapOf<String, Bitmap>()
    val frameLayerIds = mutableMapOf<String, MutableList<String>>()

    private val tmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    private val tmpCanvas = Canvas(tmp)
    private val paint = Paint().apply { isFilterBitmap = true }

    init {
        // Seed from project
        project.layers.forEach { ensureLayer(it) }
        project.frames.forEach { f ->
            frameLayerIds[f.id] = f.layerIds.toMutableList()
            f.layerIds.forEach { id -> ensureLayerById(id) }
        }
        if (project.frames.isEmpty()) {
            val frame = Frame(id = "f_0", index = 0, layerIds = project.layers.map { it.id }.toMutableList())
            project.frames.add(frame)
            frameLayerIds[frame.id] = frame.layerIds.toMutableList()
        }
    }

    fun ensureLayer(layer: Layer): Bitmap = layers.getOrPut(layer.id) {
        Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.TRANSPARENT) }
    }

    fun ensureLayerById(id: String): Bitmap = layers.getOrPut(id) {
        Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.TRANSPARENT) }
    }

    fun bitmapFor(layerId: String): Bitmap = ensureLayerById(layerId)

    fun syncProject() {
        project.layers.forEach { ensureLayer(it) }
        project.frames.forEach { frameLayerIds.getOrPut(it.id) { it.layerIds.toMutableList() } }
    }

    fun compositeFrame(frameId: String, out: Bitmap, onion: List<Pair<Bitmap, Float>> = emptyList()) {
        out.eraseColor(Color.TRANSPARENT)
        val canvas = Canvas(out)
        // Onion skin behind
        onion.forEach { (bmp, alpha) ->
            paint.alpha = (alpha * 255).toInt().coerceIn(0, 255)
            paint.xfermode = null
            canvas.drawBitmap(bmp, 0f, 0f, paint)
        }
        paint.alpha = 255
        val ids = frameLayerIds[frameId] ?: project.frames.firstOrNull { it.id == frameId }?.layerIds ?: project.layers.map { it.id }
        // bottom to top
        ids.forEach { layerId ->
            val layer = project.layers.firstOrNull { it.id == layerId } ?: return@forEach
            if (!layer.visible) return@forEach
            val bmp = layers[layerId] ?: return@forEach
            paint.alpha = (layer.opacity.coerceIn(0f, 1f) * 255).toInt()
            if (layer.blendMode == BlendMode.NORMAL) {
                paint.xfermode = null
                canvas.drawBitmap(bmp, 0f, 0f, paint)
            } else {
                blendOnto(out, bmp, layer.blendMode, layer.opacity)
            }
        }
        paint.alpha = 255
        paint.xfermode = null
    }

    private fun blendOnto(dst: Bitmap, src: Bitmap, mode: BlendMode, opacity: Float) {
        val pixelsDst = IntArray(width * height)
        val pixelsSrc = IntArray(width * height)
        dst.getPixels(pixelsDst, 0, width, 0, 0, width, height)
        src.getPixels(pixelsSrc, 0, width, 0, 0, width, height)
        val op = opacity.coerceIn(0f, 1f)
        for (i in pixelsSrc.indices) {
            val sa = ((pixelsSrc[i] ushr 24) and 0xFF) / 255f * op
            if (sa <= 0f) continue
            val s = (pixelsSrc[i] and 0x00FFFFFF) or ((sa * 255).toInt() shl 24)
            pixelsDst[i] = BlendMath.blend(s.toLong() and 0xFFFFFFFFL, pixelsDst[i].toLong() and 0xFFFFFFFFL, mode).toInt()
        }
        dst.setPixels(pixelsDst, 0, width, 0, 0, width, height)
    }

    fun recycle() {
        layers.values.forEach { if (!it.isRecycled) it.recycle() }
        layers.clear()
        if (!tmp.isRecycled) tmp.recycle()
    }
}
