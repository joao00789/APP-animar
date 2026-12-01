package com.atelie.studio.core.model

import kotlinx.serialization.Serializable

@Serializable
enum class PaletteScope {
    GLOBAL,
    PROJECT,
}

@Serializable
data class Palette(
    val id: String,
    var name: String,
    var identityColor: Long = 0xFF38594E,
    var scope: PaletteScope = PaletteScope.GLOBAL,
    var projectId: String? = null,
    var sortOrder: Int = 0,
    val colors: MutableList<PaletteColor> = mutableListOf(),
)

@Serializable
data class PaletteColor(
    val id: String,
    var color: Long,
    var name: String? = null,
    var sortOrder: Int = 0,
)

@Serializable
data class SwatchCollection(
    val id: String,
    var name: String,
    val colors: MutableList<Long> = mutableListOf(),
)

@Serializable
data class ColorHistory(
    val colors: MutableList<Long> = mutableListOf(),
) {
    fun push(color: Long, limit: Int = 48) {
        colors.remove(color)
        colors.add(0, color)
        while (colors.size > limit) colors.removeAt(colors.size - 1)
    }
}

@Serializable
enum class GradientType {
    LINEAR,
    RADIAL,
}

@Serializable
data class GradientStop(
    val id: String,
    val position: Float,
    val color: Long,
)

@Serializable
data class GradientPreset(
    val id: String,
    var name: String,
    var type: GradientType = GradientType.LINEAR,
    var angle: Float = 0f,
    val stops: MutableList<GradientStop> = mutableListOf(),
)

@Serializable
enum class PatternCategory {
    GEOMETRIC,
    FLORAL,
    ABSTRACT,
    REPETITIVE,
    ARTISTIC,
    CUSTOM,
}

@Serializable
data class PatternInfo(
    val id: String,
    var name: String,
    val category: PatternCategory,
    val assetPath: String? = null,
    val builtIn: Boolean = false,
    val tileSize: Int = 64,
)

@Serializable
data class HarmonyRequest(
    val baseColor: Long,
    val type: String,
    val count: Int = 5,
)
