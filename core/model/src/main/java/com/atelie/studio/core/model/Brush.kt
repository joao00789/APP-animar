package com.atelie.studio.core.model

import kotlinx.serialization.Serializable

/** Famílias de pincéis implementadas pelo motor. */
@Serializable
enum class BrushCategory {
    PENCIL,
    MECHANICAL_PENCIL,
    SKETCH_PENCIL,
    INK_PEN,
    TECHNICAL_PEN,
    MARKER,
    AIRBRUSH,
    WATERCOLOR,
    OIL,
    ACRYLIC,
    SOFT,
    HARD,
    TEXTURE,
    PIXEL,
    NEON,
    SMUDGE,
}

/** Modos de borracha. Comportamentos distintos no motor de pincéis. */
@Serializable
enum class EraserMode {
    /** Apaga completamente o conteúdo da camada ativa. */
    STANDARD,
    /** Remove parcialmente, com transição suave. */
    SOFT,
    /** Reduz a intensidade visual, preservando a camada (esboço apagado). */
    SKETCH,
    /** Área pequena e precisa. */
    PRECISION,
}

/** Ferramentas disponíveis na área de trabalho. */
@Serializable
enum class Tool {
    BRUSH,
    ERASER,
    BUCKET,
    EYEDROPPER,
    TRANSFORM,
    RULER,
    SYMMETRY,
    GUIDE,
    FRAME_SELECT,
}

/**
 * Parâmetros completos de um pincel. Todos os valores são normalizados entre 0f e 1f
 * quando representam intensidade, proporção ou probabilidade.
 */
@Serializable
data class BrushSettings(
    val size: Float = 12f,
    val opacity: Float = 1f,
    val flow: Float = 1f,
    val smoothing: Float = 0.45f,
    val hardness: Float = 0.75f,
    val spacing: Float = 0.08f,
    val textureId: String? = null,
    val rotation: Float = 0f,
    val pressureEnabled: Boolean = true,
    val pressureSize: Float = 1f,
    val pressureOpacity: Float = 0.6f,
    val scatter: Float = 0f,
    val jitter: Float = 0f,
    /** Cor ARGB compactada (0xAARRGGBB) usada pelo pincel neon. */
    val primaryColor: Long = 0xFF00E5FF,
    /** Cor ARGB secundária opcional, também para efeitos neon. */
    val secondaryColor: Long? = null,
    val neonIntensity: Float = 1f,
    val neonGlow: Float = 0.6f,
    val neonBlur: Float = 12f,
    val eraserMode: EraserMode = EraserMode.STANDARD,
)

@Serializable
data class BrushPreset(
    val id: String,
    val name: String,
    val category: BrushCategory,
    val settings: BrushSettings = BrushSettings(),
    val builtIn: Boolean = true,
    val description: String = "",
)
