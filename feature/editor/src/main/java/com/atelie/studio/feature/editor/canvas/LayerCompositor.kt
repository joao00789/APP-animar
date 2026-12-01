package com.atelie.studio.feature.editor.canvas

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import com.atelie.studio.core.model.BlendMode
import com.atelie.studio.core.model.Project
import com.atelie.studio.engine.layer.BlendMath

class LayerCompositor(private val width: Int, private val height: Int) {
    private val paint = Paint().apply { isFilterBitmap = true }

    fun composite(project: Project, store: LayerBitmapStore, frameId: String, out: Bitmap) {
        out.eraseColor(Color.TRANSPARENT)
        val canvas = Canvas(out)
        val frame = project.frames.firstOrNull { it.id == frameId } ?: return
        val layerIds = frame.layerIds.ifEmpty { project.layers.map { it.id } }
        // bottom to top in project.layers order, filtered by frame layerIds
        project.layers.filter { it.id in layerIds }.forEach { layer ->
            if (!layer.visible) return@forEach
            val bmp = store.get(frameId, layer.id)
            val opacity = layer.opacity.coerceIn(0f, 1f)
            if (opacity <= 0f) return@forEach
            if (layer.blendMode == BlendMode.NORMAL) {
                paint.alpha = (opacity * 255).toInt()
                paint.xfermode = null
                canvas.drawBitmap(bmp, 0f, 0f, paint)
            } else {
                blendBitmap(out, bmp, layer.blendMode, opacity)
            }
        }
        paint.alpha = 255
        paint.xfermode = null
    }

    private fun blendBitmap(dst: Bitmap, src: Bitmap, mode: BlendMode, opacity: Float) {
        val count = width * height
        val d = IntArray(count)
        val s = IntArray(count)
        dst.getPixels(d, 0, width, 0, 0, width, height)
        src.getPixels(s, 0, width, 0, 0, width, height)
        for (i in 0 until count) {
            val sa = ((s[i] ushr 24) and 0xFF)
            if (sa == 0) continue
            val srcPx = ((sa * opacity).toInt().coerceIn(0, 255) shl 24) or (s[i] and 0x00FFFFFF)
            val blended = BlendMath.blend(srcPx.toLong() and 0xFFFFFFFFL, d[i].toLong() and 0xFFFFFFFFL, mode)
            d[i] = blended.toInt()
        }
        dst.setPixels(d, 0, width, 0, 0, width, height)
    }
}
