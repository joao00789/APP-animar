package com.atelie.studio.engine.brush

import com.atelie.studio.core.model.BrushSettings
import com.atelie.studio.core.model.EraserMode
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin
import kotlin.random.Random

data class BrushPoint(val x: Float, val y: Float, val pressure: Float)

data class BrushStamp(
    val x: Float,
    val y: Float,
    val radius: Float,
    val alpha: Float,
    val rotation: Float,
    val textureId: String?,
)

/**
 * Geração geométrica dos carimbos de um traço. Não desenha pixels diretamente:
 * o renderizador da área de desenho consome esta lista e aplica o blend da camada.
 */
object BrushEngine {

    fun pressureFactor(settings: BrushSettings, pressure: Float): Float {
        if (!settings.pressureEnabled) return 1f
        val p = pressure.coerceIn(0.05f, 1f)
        return (p * settings.pressureSize).coerceIn(0.15f, 1.5f)
    }

    fun effectiveSize(settings: BrushSettings, pressure: Float): Float =
        max(0.5f, settings.size * pressureFactor(settings, pressure))

    fun effectiveAlpha(settings: BrushSettings, pressure: Float): Float {
        val base = (settings.opacity * settings.flow).coerceIn(0f, 1f)
        if (!settings.pressureEnabled) return base
        val p = pressure.coerceIn(0.05f, 1f)
        val factor = 1f - settings.pressureOpacity + settings.pressureOpacity * p
        return (base * factor).coerceIn(0f, 1f)
    }

    /** Perfil de dureza: 1 no centro, 0 na borda. */
    fun hardnessProfile(distanceNormalized: Float, hardness: Float): Float {
        val d = distanceNormalized.coerceIn(0f, 1f)
        val h = hardness.coerceIn(0f, 1f)
        return when {
            d <= h -> 1f
            else -> 1f - ((d - h) / (1f - h).coerceAtLeast(0.001f))
        }
    }

    /**
     * Interpola carimbos entre dois pontos usando o espaçamento configurado.
     * Espaçamento 1f gera apenas um carimbo por amostra (ideal para pixel art).
     */
    fun stampsBetween(
        from: BrushPoint,
        to: BrushPoint,
        settings: BrushSettings,
        random: Random = Random.Default,
    ): List<BrushStamp> {
        val dx = to.x - from.x
        val dy = to.y - from.y
        val distance = hypot(dx, dy)
        val spacingPx = max(0.5f, effectiveSize(settings, to.pressure) * settings.spacing)
        val steps = if (settings.spacing >= 1f) 1 else max(1, (distance / spacingPx).toInt() + 1)
        val output = ArrayList<BrushStamp>(steps)

        for (i in 0 until steps) {
            val t = if (steps == 1) 1f else i / (steps - 1).toFloat()
            val pressure = from.pressure + (to.pressure - from.pressure) * t
            val jitterX = if (settings.jitter > 0f) (random.nextFloat() - 0.5f) * settings.size * settings.jitter else 0f
            val jitterY = if (settings.jitter > 0f) (random.nextFloat() - 0.5f) * settings.size * settings.jitter else 0f
            val angle = Math.toRadians(settings.rotation.toDouble()).toFloat()
            val scatterRadius = settings.scatter * settings.size * random.nextFloat()
            val scatterX = cos(angle) * scatterRadius
            val scatterY = sin(angle) * scatterRadius

            output += BrushStamp(
                x = from.x + dx * t + jitterX + scatterX,
                y = from.y + dy * t + jitterY + scatterY,
                radius = effectiveSize(settings, pressure) / 2f,
                alpha = effectiveAlpha(settings, pressure),
                rotation = settings.rotation,
                textureId = settings.textureId,
            )
        }
        return output
    }

    /**
     * Borracha suave/esboço: em vez de apagar com SRC_OUT puro, reduz a alfa
     * progressivamente. Isso preserva o comportamento das camadas.
     */
    fun eraserAlpha(mode: EraserMode, intensity: Float, pressure: Float): Float {
        val p = pressure.coerceIn(0.1f, 1f)
        return when (mode) {
            EraserMode.STANDARD -> 1f
            EraserMode.SOFT -> (intensity * p).coerceIn(0f, 1f)
            EraserMode.SKETCH -> (intensity * 0.35f * p).coerceIn(0f, 1f)
            EraserMode.PRECISION -> 1f
        }
    }
}

/** Parâmetros do efeito neon, consumidos pelo compositor com blur em duas camadas. */
data class NeonRenderSpec(
    val coreColor: Long,
    val glowColor: Long,
    val intensity: Float,
    val glowRadius: Float,
    val blurRadius: Float,
    val opacity: Float,
) {
    companion object {
        fun from(settings: BrushSettings): NeonRenderSpec = NeonRenderSpec(
            coreColor = settings.primaryColor,
            glowColor = settings.secondaryColor ?: settings.primaryColor,
            intensity = settings.neonIntensity.coerceIn(0f, 2f),
            glowRadius = settings.size * (0.5f + settings.neonGlow),
            blurRadius = settings.neonBlur,
            opacity = settings.opacity,
        )
    }
}
