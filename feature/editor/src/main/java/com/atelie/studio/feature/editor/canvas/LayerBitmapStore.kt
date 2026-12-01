package com.atelie.studio.feature.editor.canvas

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import com.atelie.studio.core.model.Frame
import com.atelie.studio.core.model.Layer
import com.atelie.studio.core.model.Project

/** Holds in-memory bitmaps for layers. For animation, bitmaps are keyed by (frameId, layerId). */
class LayerBitmapStore(val width: Int, val height: Int) {
    private val bitmaps = HashMap<String, Bitmap>()

    private fun key(frameId: String, layerId: String) = "$frameId::$layerId"

    fun get(frameId: String, layerId: String): Bitmap {
        return bitmaps.getOrPut(key(frameId, layerId)) {
            Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.TRANSPARENT) }
        }
    }

    fun has(frameId: String, layerId: String) = bitmaps.containsKey(key(frameId, layerId))

    fun put(frameId: String, layerId: String, bmp: Bitmap) {
        bitmaps[key(frameId, layerId)] = bmp
    }

    fun copyForFrame(fromFrameId: String, toFrameId: String, layerIds: List<String>) {
        layerIds.forEach { lid ->
            val src = get(fromFrameId, lid)
            val dst = src.copy(Bitmap.Config.ARGB_8888, true)
            put(toFrameId, lid, dst)
        }
    }

    fun removeFrame(frameId: String) {
        val keys = bitmaps.keys.filter { it.startsWith("$frameId::") }
        keys.forEach { k -> bitmaps.remove(k)?.recycle() }
    }

    fun removeLayer(layerId: String) {
        val keys = bitmaps.keys.filter { it.endsWith("::$layerId") }
        keys.forEach { k -> bitmaps.remove(k)?.recycle() }
    }

    fun snapshot(frameId: String, layerId: String): Bitmap = get(frameId, layerId).copy(Bitmap.Config.ARGB_8888, true)

    fun recycle() {
        bitmaps.values.forEach { if (!it.isRecycled) it.recycle() }
        bitmaps.clear()
    }

    fun ensureProject(project: Project) {
        project.frames.forEach { frame ->
            val ids = frame.layerIds.ifEmpty { project.layers.map { it.id } }
            ids.forEach { get(frame.id, it) }
        }
    }
}
