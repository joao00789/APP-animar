package com.atelie.studio.engine.drawing

import kotlin.math.cos
import kotlin.math.sin

data class CanvasPoint(val x: Float, val y: Float)
data class ScreenPoint(val x: Float, val y: Float)

/**
 * Transformação da área de desenho: zoom, pan e rotação.
 * Todas as conversões usam o centro da viewport como origem.
 */
class Viewport(
    var width: Float = 1080f,
    var height: Float = 1920f,
) {
    var scale: Float = 1f
        private set
    var rotationDegrees: Float = 0f
        private set
    var offsetX: Float = 0f
        private set
    var offsetY: Float = 0f
        private set

    fun screenToCanvas(point: ScreenPoint): CanvasPoint {
        val cx = width / 2f
        val cy = height / 2f
        val dx = point.x - cx - offsetX
        val dy = point.y - cy - offsetY
        val rad = Math.toRadians((-rotationDegrees).toDouble())
        val c = cos(rad).toFloat()
        val s = sin(rad).toFloat()
        return CanvasPoint(
            x = (dx * c - dy * s) / scale + cx,
            y = (dx * s + dy * c) / scale + cy,
        )
    }

    fun canvasToScreen(point: CanvasPoint): ScreenPoint {
        val cx = width / 2f
        val cy = height / 2f
        val dx = (point.x - cx) * scale
        val dy = (point.y - cy) * scale
        val rad = Math.toRadians(rotationDegrees.toDouble())
        val c = cos(rad).toFloat()
        val s = sin(rad).toFloat()
        return ScreenPoint(
            x = dx * c - dy * s + cx + offsetX,
            y = dx * s + dy * c + cy + offsetY,
        )
    }

    fun zoomAt(factor: Float, screenX: Float, screenY: Float) {
        val before = screenToCanvas(ScreenPoint(screenX, screenY))
        scale = (scale * factor).coerceIn(MIN_SCALE, MAX_SCALE)
        val after = screenToCanvas(ScreenPoint(screenX, screenY))
        offsetX += (after.x - before.x) * scale
        offsetY += (after.y - before.y) * scale
    }

    fun panBy(dx: Float, dy: Float) {
        offsetX += dx
        offsetY += dy
    }

    fun rotateBy(deltaDegrees: Float) {
        rotationDegrees = (rotationDegrees + deltaDegrees) % 360f
    }

    fun reset() {
        scale = 1f
        rotationDegrees = 0f
        offsetX = 0f
        offsetY = 0f
    }

    fun fit(canvasWidth: Int, canvasHeight: Int, padding: Float = 24f) {
        width = canvasWidth.toFloat()
        height = canvasHeight.toFloat()
        val sx = (width - padding * 2f) / canvasWidth
        val sy = (height - padding * 2f) / canvasHeight
        scale = minOf(sx, sy).coerceIn(MIN_SCALE, MAX_SCALE)
        offsetX = 0f
        offsetY = 0f
    }

    companion object {
        const val MIN_SCALE = 0.1f
        const val MAX_SCALE = 16f
    }
}
