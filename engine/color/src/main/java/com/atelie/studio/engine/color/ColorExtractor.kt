package com.atelie.studio.engine.color

import android.graphics.Bitmap
import kotlin.math.max
import kotlin.math.sqrt

/**
 * Extrai as tonalidades principais de uma imagem importada.
 * Usa quantização em bins de 4 bits por canal e amostragem adaptativa para não travar
 * dispositivos intermediários.
 */
object ColorExtractor {

    private const val BIN_BITS = 4
    private const val MAX_SAMPLES = 24_000

    fun extract(bitmap: Bitmap, count: Int = 8, minSaturation: Float = 0.08f): List<Long> {
        val width = bitmap.width
        val height = bitmap.height
        if (width == 0 || height == 0) return emptyList()

        val total = width.toLong() * height.toLong()
        val step = max(1, sqrt(total / MAX_SAMPLES.toDouble()).toInt())
        val bins = HashMap<Int, Int>()
        val representatives = HashMap<Int, Long>()

        for (y in 0 until height step step) {
            for (x in 0 until width step step) {
                val pixel = bitmap.getPixel(x, y)
                val color = pixel.toLong() and 0xFFFFFFFFL
                if (ColorMath.alpha(color) < 160) continue
                val hsv = ColorMath.rgbToHsv(color)
                if (hsv.s < minSaturation && hsv.v < 0.12f) continue

                val r = ColorMath.red(color) shr (8 - BIN_BITS)
                val g = ColorMath.green(color) shr (8 - BIN_BITS)
                val b = ColorMath.blue(color) shr (8 - BIN_BITS)
                val key = (r shl (BIN_BITS * 2)) or (g shl BIN_BITS) or b
                bins[key] = (bins[key] ?: 0) + 1
                representatives.putIfAbsent(key, color)
            }
        }

        val sorted = bins.entries.sortedByDescending { it.value }
        val result = mutableListOf<Long>()
        for ((key, frequency) in sorted) {
            val candidate = representatives[key] ?: continue
            if (frequency < 3) continue
            if (result.any { ColorMath.distance(it, candidate) < 42f }) continue
            result += candidate
            if (result.size >= count) break
        }
        return result
    }
}
