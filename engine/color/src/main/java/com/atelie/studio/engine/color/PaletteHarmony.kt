package com.atelie.studio.engine.color

/** Geradores de combinações harmônicas a partir de uma cor base. */
enum class HarmonyType {
    MONOCHROMATIC,
    COMPLEMENTARY,
    ANALOGOUS,
    TRIADIC,
    TETRADIC,
    SPLIT_COMPLEMENTARY,
    TINTS,
    SHADES,
    HARMONIOUS,
}

object PaletteHarmony {

    fun generate(baseColor: Long, type: HarmonyType, count: Int = 5): List<Long> {
        val safeCount = count.coerceIn(2, 12)
        val hsv = ColorMath.rgbToHsv(baseColor)
        val a = ColorMath.alpha(baseColor)

        return when (type) {
            HarmonyType.MONOCHROMATIC -> (0 until safeCount).map { i ->
                val t = i / (safeCount - 1).coerceAtLeast(1).toFloat()
                val v = (hsv.v * (0.45f + 0.55f * t)).coerceIn(0f, 1f)
                ColorMath.hsvToRgb(hsv.copy(v = v), a)
            }

            HarmonyType.COMPLEMENTARY -> listOf(
                baseColor,
                ColorMath.shiftHue(baseColor, 180f),
            )

            HarmonyType.ANALOGOUS -> (0 until safeCount).map { i ->
                val offset = (i - (safeCount - 1) / 2f) * (60f / safeCount)
                ColorMath.shiftHue(baseColor, offset)
            }

            HarmonyType.TRIADIC -> (0 until safeCount).map { i ->
                ColorMath.shiftHue(baseColor, (i * 120f) % 360f)
            }

            HarmonyType.TETRADIC -> (0 until safeCount).map { i ->
                ColorMath.shiftHue(baseColor, (i * 90f) % 360f)
            }

            HarmonyType.SPLIT_COMPLEMENTARY -> listOf(
                baseColor,
                ColorMath.shiftHue(baseColor, 150f),
                ColorMath.shiftHue(baseColor, 210f),
            )

            HarmonyType.TINTS -> (0 until safeCount).map { i ->
                val t = i / (safeCount - 1).coerceAtLeast(1).toFloat()
                ColorMath.mix(baseColor, 0xFFFFFFFF, t * 0.75f)
            }

            HarmonyType.SHADES -> (0 until safeCount).map { i ->
                val t = i / (safeCount - 1).coerceAtLeast(1).toFloat()
                ColorMath.mix(baseColor, 0xFF000000, t * 0.75f)
            }

            HarmonyType.HARMONIOUS -> {
                val offsets = listOf(0f, 30f, 150f, 210f, 330f)
                offsets.take(safeCount).map { ColorMath.shiftHue(baseColor, it) }
            }
        }.distinct()
    }

    fun fromName(name: String): HarmonyType? = runCatching {
        HarmonyType.valueOf(name.trim().uppercase())
    }.getOrNull()
}
