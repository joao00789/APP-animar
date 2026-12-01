package com.atelie.studio.feature.editor.canvas

import android.graphics.Bitmap
import android.graphics.Color
import com.atelie.studio.core.model.Project

class LayerBitmapStore(val width: Int, val height: Int) {
    private val bitmaps = HashMap<String, Bitmap>()
    private fun key(frameId: String, layerId: String) = "$frameId::$layerId"

    fun get(frameId: String, layerId: String): Bitmap = bitmaps.getOrPut(key(frameId, layerId)) {
        Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.TRANSPARENT) }
    }
    fun has(frameId: String, layerId: String) = bitmaps.containsKey(key(frameId, layerId))
    fun put(frameId: String, layerId: String, bmp: Bitmap) { bitmaps[key(frameId, layerId)]?.takeIf { it != bmp && !it.isRecycled }?.recycle(); bitmaps[key(frameId, layerId)] = bmp }
    fun removeFrame(frameId: String) { bitmaps.keys.filter { it.startsWith("$frameId::") }.forEach { k -> bitmaps.remove(k)?.recycle() } }
    fun removeLayer(layerId: String) { bitmaps.keys.filter { it.endsWith("::$layerId") }.forEach { k -> bitmaps.remove(k)?.recycle() } }
    fun snapshot(frameId: String, layerId: String): Bitmap = get(frameId, layerId).copy(Bitmap.Config.ARGB_8888, true)
    fun ensureProject(project: Project) {
        project.frames.forEach { frame ->
            val ids = frame.layerIds.ifEmpty { project.layers.map { it.id } }
            ids.forEach { get(frame.id, it) }
        }
    }
    fun allPixels(): Map<String, Bitmap> = bitmaps.mapKeys { it.key }
    fun loadPixels(pixels: Map<String, Bitmap>) {
        pixels.forEach { (k, bmp) ->
            if (bmp.width == width && bmp.height == height) {
                putByKey(k, bmp.copy(Bitmap.Config.ARGB_8888, true))
            } else {
                val scaled = Bitmap.createScaledBitmap(bmp, width, height, true)
                putByKey(k, scaled)
            }
        }
    }
    private fun putByKey(k: String, bmp: Bitmap) { bitmaps[k]?.takeIf { !it.isRecycled }?.recycle(); bitmaps[k] = bmp }
    fun recycle() { bitmaps.values.forEach { if (!it.isRecycled) it.recycle() }; bitmaps.clear() }
}
