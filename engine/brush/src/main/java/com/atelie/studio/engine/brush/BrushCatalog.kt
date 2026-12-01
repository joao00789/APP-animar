package com.atelie.studio.engine.brush

import com.atelie.studio.core.model.BrushCategory
import com.atelie.studio.core.model.BrushPreset
import com.atelie.studio.core.model.BrushSettings

/** Catálogo de pincéis embutidos. Configurações são ajustáveis e salváveis pelo usuário. */
object BrushCatalog {

    val builtIn: List<BrushPreset> = listOf(
        preset("pencil", "Lápis", BrushCategory.PENCIL, BrushSettings(size = 6f, opacity = 0.85f, hardness = 0.6f, textureId = "paper", spacing = 0.05f), "Lápis tradicional com granulação de papel."),
        preset("mechanical", "Lápis Mecânico", BrushCategory.MECHANICAL_PENCIL, BrushSettings(size = 2f, opacity = 1f, hardness = 1f, pressureSize = 0.35f, spacing = 0.02f), "Traço preciso de espessura constante."),
        preset("sketch", "Lápis de Esboço", BrushCategory.SKETCH_PENCIL, BrushSettings(size = 9f, opacity = 0.55f, hardness = 0.45f, smoothing = 0.7f, textureId = "graphite", jitter = 0.08f), "Esboço solto e suave."),
        preset("ink", "Caneta de Tinta", BrushCategory.INK_PEN, BrushSettings(size = 5f, opacity = 1f, hardness = 0.95f, flow = 1f, spacing = 0.02f), "Tinta fluida com bordas definidas."),
        preset("technical", "Caneta Técnica", BrushCategory.TECHNICAL_PEN, BrushSettings(size = 3f, opacity = 1f, hardness = 1f, pressureSize = 0f, spacing = 0.01f), "Linha técnica perfeita, sem variação de pressão."),
        preset("marker", "Marcador", BrushCategory.MARKER, BrushSettings(size = 18f, opacity = 0.9f, hardness = 0.85f, flow = 0.9f, spacing = 0.06f), "Marcador com cobertura uniforme."),
        preset("airbrush", "Aerógrafo", BrushCategory.AIRBRUSH, BrushSettings(size = 42f, opacity = 0.5f, hardness = 0.05f, flow = 0.35f, spacing = 0.03f), "Neblina suave de tinta."),
        preset("watercolor", "Aquarela", BrushCategory.WATERCOLOR, BrushSettings(size = 28f, opacity = 0.4f, hardness = 0.2f, flow = 0.5f, textureId = "water", scatter = 0.18f), "Pigmento úmido com bordas suaves."),
        preset("oil", "Pincel a Óleo", BrushCategory.OIL, BrushSettings(size = 24f, opacity = 0.95f, hardness = 0.65f, textureId = "bristle", rotation = 12f, scatter = 0.06f), "Cerdas densas e textura de tinta."),
        preset("acrylic", "Pincel Acrílico", BrushCategory.ACRYLIC, BrushSettings(size = 20f, opacity = 0.98f, hardness = 0.8f, textureId = "flat", spacing = 0.05f), "Cobertura opaca com leve textura."),
        preset("soft", "Pincel Macio", BrushCategory.SOFT, BrushSettings(size = 30f, opacity = 0.7f, hardness = 0.08f, spacing = 0.04f), "Bordas muito suaves."),
        preset("hard", "Pincel Rígido", BrushCategory.HARD, BrushSettings(size = 16f, opacity = 1f, hardness = 1f, spacing = 0.04f), "Bordas nítidas e sem desfoque."),
        preset("texture", "Pincel Texturizado", BrushCategory.TEXTURE, BrushSettings(size = 26f, opacity = 0.8f, hardness = 0.55f, textureId = "noise", scatter = 0.12f), "Aplica textura de grade."),
        preset("pixel", "Pincel Pixel", BrushCategory.PIXEL, BrushSettings(size = 8f, opacity = 1f, hardness = 1f, spacing = 1f, pressureSize = 0f), "Pixel art sem anti-aliasing."),
        preset("neon", "Neon", BrushCategory.NEON, BrushSettings(size = 10f, opacity = 1f, hardness = 0.9f, neonIntensity = 1f, neonGlow = 0.75f, neonBlur = 14f, primaryColor = 0xFF00E5FF, secondaryColor = 0xFFFF4FD8), "Brilho real com halo e cor secundária."),
        preset("smudge", "Fusão / Smudge", BrushCategory.SMUDGE, BrushSettings(size = 22f, opacity = 0.6f, hardness = 0.4f, flow = 0.5f), "Mistura as cores da camada ativa."),
    )

    private fun preset(
        id: String,
        name: String,
        category: BrushCategory,
        settings: BrushSettings,
        description: String,
    ) = BrushPreset(id, name, category, settings, true, description)

    fun find(id: String): BrushPreset? = builtIn.firstOrNull { it.id == id }

    fun byCategory(category: BrushCategory): List<BrushPreset> =
        builtIn.filter { it.category == category }

    fun defaultSettings(category: BrushCategory): BrushSettings =
        builtIn.firstOrNull { it.category == category }?.settings ?: BrushSettings()
}
