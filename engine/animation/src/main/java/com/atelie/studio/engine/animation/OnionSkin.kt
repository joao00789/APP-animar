package com.atelie.studio.engine.animation

import com.atelie.studio.core.model.OnionSkinSettings

data class OnionLayer(
    val frameIndex: Int,
    val alpha: Float,
    val tint: Long,
    val isBefore: Boolean,
    val distance: Int,
)

/** Calcula quais frames devem ser desenhados como casca de cebola. */
object OnionSkin {

    fun layersFor(
        current: Int,
        totalFrames: Int,
        settings: OnionSkinSettings,
    ): List<OnionLayer> {
        if (!settings.enabled || totalFrames <= 1) return emptyList()
        val output = mutableListOf<OnionLayer>()
        val stepAlpha = settings.opacity.coerceIn(0f, 1f)

        for (distance in 1..settings.framesBefore.coerceAtLeast(0)) {
            val index = current - distance
            if (index < 0) break
            output += OnionLayer(
                frameIndex = index,
                alpha = stepAlpha / distance,
                tint = settings.tintBefore,
                isBefore = true,
                distance = distance,
            )
        }
        for (distance in 1..settings.framesAfter.coerceAtLeast(0)) {
            val index = current + distance
            if (index >= totalFrames) break
            output += OnionLayer(
                frameIndex = index,
                alpha = stepAlpha / distance,
                tint = settings.tintAfter,
                isBefore = false,
                distance = distance,
            )
        }
        return output.sortedBy { it.distance }
    }
}
