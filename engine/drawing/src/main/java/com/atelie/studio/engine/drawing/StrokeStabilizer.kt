package com.atelie.studio.engine.drawing

import kotlin.math.hypot

data class StrokePoint(
    val x: Float,
    val y: Float,
    val pressure: Float = 1f,
    val tiltX: Float = 0f,
    val tiltY: Float = 0f,
    val timeMs: Long = System.currentTimeMillis(),
)

/**
 * Suavização de traço com média móvel ponderada.
 * strength 0 = sem suavização; strength 1 = máxima estabilização (com leve atraso).
 */
class StrokeStabilizer(private var strength: Float = 0.5f) {

    private var last: StrokePoint? = null

    fun setStrength(value: Float) {
        strength = value.coerceIn(0f, 1f)
    }

    fun reset() {
        last = null
    }

    fun filter(point: StrokePoint): StrokePoint {
        val previous = last ?: return point.also { last = it }
        val weight = strength.coerceIn(0f, 0.95f)
        val inv = 1f - weight
        val distance = hypot(point.x - previous.x, point.y - previous.y)
        // Em movimentos muito rápidos, reduz a suavização para evitar atraso visível.
        val dynamic = if (distance > 24f) weight * 0.35f else weight
        val filtered = StrokePoint(
            x = previous.x * dynamic + point.x * (1f - dynamic),
            y = previous.y * dynamic + point.y * (1f - dynamic),
            pressure = previous.pressure * dynamic + point.pressure * (1f - dynamic),
            tiltX = point.tiltX,
            tiltY = point.tiltY,
            timeMs = point.timeMs,
        )
        last = filtered
        return filtered
    }

    /** Remove tremor ignorando amostras muito próximas no tempo/espaço. */
    fun shouldSample(point: StrokePoint, minDistance: Float = 0.8f): Boolean {
        val previous = last ?: return true
        return hypot(point.x - previous.x, point.y - previous.y) >= minDistance
    }
}

/** Correção de tremor baseada em interpolação de Catmull-Rom simplificada. */
object StrokeSmoother {
    fun smooth(points: List<StrokePoint>, strength: Float = 0.5f): List<StrokePoint> {
        if (points.size < 3 || strength <= 0f) return points
        val k = strength.coerceIn(0f, 1f)
        return points.mapIndexed { index, p ->
            if (index == 0 || index == points.lastIndex) return@mapIndexed p
            val prev = points[index - 1]
            val next = points[index + 1]
            StrokePoint(
                x = p.x * (1f - k) + ((prev.x + next.x) / 2f) * k,
                y = p.y * (1f - k) + ((prev.y + next.y) / 2f) * k,
                pressure = p.pressure * (1f - k) + ((prev.pressure + next.pressure) / 2f) * k,
                tiltX = p.tiltX,
                tiltY = p.tiltY,
                timeMs = p.timeMs,
            )
        }
    }
}
