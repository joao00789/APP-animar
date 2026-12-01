package com.atelie.studio.engine.color

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

data class Rgb(val r: Int, val g: Int, val b: Int)
data class Hsv(val h: Float, val s: Float, val v: Float)
data class Hsl(val h: Float, val s: Float, val l: Float)

/**
 * Conversões e operações de cor. As cores são representadas como Long ARGB (0xAARRGGBB).
 * Nenhuma conversão depende de Android, para poder ser testada isoladamente.
 */
object ColorMath {

    fun argb(a: Int, r: Int, g: Int, b: Int): Long =
        ((a and 0xFF).toLong() shl 24) or
            ((r and 0xFF).toLong() shl 16) or
            ((g and 0xFF).toLong() shl 8) or
            (b and 0xFF).toLong()

    fun alpha(color: Long): Int = ((color shr 24) and 0xFF).toInt()
    fun red(color: Long): Int = ((color shr 16) and 0xFF).toInt()
    fun green(color: Long): Int = ((color shr 8) and 0xFF).toInt()
    fun blue(color: Long): Int = (color and 0xFF).toInt()

    fun rgb(color: Long): Rgb = Rgb(red(color), green(color), blue(color))

    fun fromRgb(rgb: Rgb, alpha: Int = 0xFF): Long = argb(alpha, rgb.r, rgb.g, rgb.b)

    fun withAlpha(color: Long, alpha: Int): Long = argb(alpha, red(color), green(color), blue(color))

    fun toHex(color: Long, includeAlpha: Boolean = true): String {
        val a = alpha(color)
        val r = red(color)
        val g = green(color)
        val b = blue(color)
        return if (includeAlpha) {
            "#%02X%02X%02X%02X".format(a, r, g, b)
        } else {
            "#%02X%02X%02X".format(r, g, b)
        }
    }

    /** Aceita #RGB, #ARGB, #RRGGBB e #AARRGGBB, com ou sem '#'. */
    fun fromHex(input: String): Long? {
        val hex = input.trim().removePrefix("#")
        return runCatching {
            when (hex.length) {
                3 -> {
                    val r = hex[0].toString() + hex[0]
                    val g = hex[1].toString() + hex[1]
                    val b = hex[2].toString() + hex[2]
                    fromRgb(Rgb(r.toInt(16), g.toInt(16), b.toInt(16)))
                }
                4 -> {
                    val a = hex[0].toString() + hex[0]
                    val r = hex[1].toString() + hex[1]
                    val g = hex[2].toString() + hex[2]
                    val b = hex[3].toString() + hex[3]
                    argb(a.toInt(16), r.toInt(16), g.toInt(16), b.toInt(16))
                }
                6 -> {
                    fromRgb(
                        Rgb(
                            hex.substring(0, 2).toInt(16),
                            hex.substring(2, 4).toInt(16),
                            hex.substring(4, 6).toInt(16),
                        ),
                    )
                }
                8 -> argb(
                    hex.substring(0, 2).toInt(16),
                    hex.substring(2, 4).toInt(16),
                    hex.substring(4, 6).toInt(16),
                    hex.substring(6, 8).toInt(16),
                )
                else -> null
            }
        }.getOrNull()
    }

    fun rgbToHsv(color: Long): Hsv = rgbToHsv(red(color), green(color), blue(color))

    fun rgbToHsv(r: Int, g: Int, b: Int): Hsv {
        val rf = r / 255f
        val gf = g / 255f
        val bf = b / 255f
        val max = maxOf(rf, gf, bf)
        val min = minOf(rf, gf, bf)
        val d = max - min
        val h = when {
            d == 0f -> 0f
            max == rf -> ((gf - bf) / d) % 6f * 60f
            max == gf -> ((bf - rf) / d + 2f) * 60f
            else -> ((rf - gf) / d + 4f) * 60f
        }.let { if (it < 0f) it + 360f else it }
        val s = if (max == 0f) 0f else d / max
        return Hsv(h, s, max)
    }

    fun hsvToRgb(hsv: Hsv, alpha: Int = 0xFF): Long {
        val h = ((hsv.h % 360f) + 360f) % 360f
        val s = hsv.s.coerceIn(0f, 1f)
        val v = hsv.v.coerceIn(0f, 1f)
        val c = v * s
        val x = c * (1f - abs((h / 60f) % 2f - 1f))
        val m = v - c
        val (r, g, b) = when (h) {
            in 0f..<60f -> Triple(c, x, 0f)
            in 60f..<120f -> Triple(x, c, 0f)
            in 120f..<180f -> Triple(0f, c, x)
            in 180f..<240f -> Triple(0f, x, c)
            in 240f..<300f -> Triple(x, 0f, c)
            else -> Triple(c, 0f, x)
        }
        return argb(
            alpha,
            ((r + m) * 255f).roundToInt(),
            ((g + m) * 255f).roundToInt(),
            ((b + m) * 255f).roundToInt(),
        )
    }

    fun rgbToHsl(color: Long): Hsl = rgbToHsl(red(color), green(color), blue(color))

    fun rgbToHsl(r: Int, g: Int, b: Int): Hsl {
        val rf = r / 255f
        val gf = g / 255f
        val bf = b / 255f
        val max = maxOf(rf, gf, bf)
        val min = minOf(rf, gf, bf)
        val l = (max + min) / 2f
        val d = max - min
        if (d == 0f) return Hsl(0f, 0f, l)
        val s = d / (1f - abs(2f * l - 1f))
        val h = when {
            max == rf -> ((gf - bf) / d) % 6f * 60f
            max == gf -> ((bf - rf) / d + 2f) * 60f
            else -> ((rf - gf) / d + 4f) * 60f
        }.let { if (it < 0f) it + 360f else it }
        return Hsl(h, s, l)
    }

    fun hslToRgb(hsl: Hsl, alpha: Int = 0xFF): Long {
        val h = ((hsl.h % 360f) + 360f) % 360f
        val s = hsl.s.coerceIn(0f, 1f)
        val l = hsl.l.coerceIn(0f, 1f)
        val c = (1f - abs(2f * l - 1f)) * s
        val x = c * (1f - abs((h / 60f) % 2f - 1f))
        val m = l - c / 2f
        val (r, g, b) = when (h) {
            in 0f..<60f -> Triple(c, x, 0f)
            in 60f..<120f -> Triple(x, c, 0f)
            in 120f..<180f -> Triple(0f, c, x)
            in 180f..<240f -> Triple(0f, x, c)
            in 240f..<300f -> Triple(x, 0f, c)
            else -> Triple(c, 0f, x)
        }
        return argb(
            alpha,
            ((r + m) * 255f).roundToInt(),
            ((g + m) * 255f).roundToInt(),
            ((b + m) * 255f).roundToInt(),
        )
    }

    fun mix(a: Long, b: Long, t: Float): Long {
        val k = t.coerceIn(0f, 1f)
        return argb(
            (alpha(a) + (alpha(b) - alpha(a)) * k).roundToInt(),
            (red(a) + (red(b) - red(a)) * k).roundToInt(),
            (green(a) + (green(b) - green(a)) * k).roundToInt(),
            (blue(a) + (blue(b) - blue(a)) * k).roundToInt(),
        )
    }

    fun shiftHue(color: Long, degrees: Float): Long {
        val hsv = rgbToHsv(color)
        return hsvToRgb(hsv.copy(h = hsv.h + degrees), alpha(color))
    }

    fun lighten(color: Long, amount: Float): Long {
        val hsl = rgbToHsl(color)
        return hslToRgb(hsl.copy(l = (hsl.l + amount).coerceIn(0f, 1f)), alpha(color))
    }

    fun darken(color: Long, amount: Float): Long = lighten(color, -amount)

    /** Luminância percebida (sRGB). */
    fun luminance(color: Long): Float =
        0.2126f * red(color) + 0.7152f * green(color) + 0.0722f * blue(color)

    fun isLight(color: Long): Boolean = luminance(color) > 140f

    fun contrastText(color: Long): Long = if (isLight(color)) 0xFF1A1D21 else 0xFFF2F4F7

    /** Distância euclidiana simples no espaço RGB, útil para deduplicar paletas. */
    fun distance(a: Long, b: Long): Float {
        val dr = red(a) - red(b)
        val dg = green(a) - green(b)
        val db = blue(a) - blue(b)
        return sqrt((dr * dr + dg * dg + db * db).toFloat())
    }

    /** Interpolação de uma lista de stops de gradiente. */
    fun sampleGradient(stops: List<Pair<Float, Long>>, t: Float): Long {
        if (stops.isEmpty()) return 0xFF000000
        val sorted = stops.sortedBy { it.first }
        if (t <= sorted.first().first) return sorted.first().second
        if (t >= sorted.last().first) return sorted.last().second
        for (i in 1 until sorted.size) {
            val (p0, c0) = sorted[i - 1]
            val (p1, c1) = sorted[i]
            if (t in p0..p1) {
                val local = (t - p0) / max(0.0001f, p1 - p0)
                return mix(c0, c1, local)
            }
        }
        return sorted.last().second
    }

    /** Converte ângulo em graus para um vetor unitário usado por gradientes lineares. */
    fun angleToVector(degrees: Float): Pair<Float, Float> {
        val rad = Math.toRadians(degrees.toDouble())
        return cos(rad).toFloat() to sin(rad).toFloat()
    }

    fun clamp(value: Float, min: Float = 0f, max: Float = 1f): Float = value.coerceIn(min, max)

    fun hueDistance(h1: Float, h2: Float): Float {
        val d = abs(h1 - h2) % 360f
        return min(d, 360f - d)
    }
}
