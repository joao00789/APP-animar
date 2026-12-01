package com.atelie.studio.engine.fill

import java.util.ArrayDeque
import kotlin.math.abs

data class FillOptions(
    val tolerance: Int = 12,
    val contiguous: Boolean = true,
    /** Fecha pequenas falhas no contorno antes do preenchimento (em pixels). */
    val gapClosing: Int = 1,
    /** Expansão (>0) ou contração (<0) da área preenchida, em pixels. */
    val grow: Int = 0,
    val featherEdges: Boolean = false,
    val opacity: Float = 1f,
)

data class FillResult(
    val mask: BooleanArray,
    val pixelCount: Int,
)

/** Motor de preenchimento com detecção de limites e fechamento de falhas. */
object FillEngine {

    /** Cores vêm como Int ARGB (0xAARRGGBB), o formato nativo do Android. */
    fun fillMask(
        pixels: IntArray,
        width: Int,
        height: Int,
        startX: Int,
        startY: Int,
        options: FillOptions = FillOptions(),
    ): FillResult {
        val size = width * height
        if (size == 0 || startX !in 0 until width || startY !in 0 until height) {
            return FillResult(BooleanArray(size), 0)
        }

        val startIndex = startY * width + startX
        val seed = pixels[startIndex]

        if (!options.contiguous) {
            val mask = BooleanArray(size) { i -> colorsMatch(pixels[i], seed, options.tolerance) }
            return finalizeMask(mask, width, height, options)
        }

        var barrier = BooleanArray(size) { i -> !colorsMatch(pixels[i], seed, options.tolerance) }
        if (options.gapClosing > 0) barrier = closeMask(barrier, width, height, options.gapClosing)

        val visited = BooleanArray(size)
        val queue = ArrayDeque<Int>()
        queue.add(startIndex)
        visited[startIndex] = true
        val mask = BooleanArray(size)

        while (queue.isNotEmpty()) {
            val index = queue.removeFirst()
            mask[index] = true
            val x = index % width
            val y = index / width
            if (x > 0) enqueue(index - 1, barrier, visited, queue)
            if (x < width - 1) enqueue(index + 1, barrier, visited, queue)
            if (y > 0) enqueue(index - width, barrier, visited, queue)
            if (y < height - 1) enqueue(index + width, barrier, visited, queue)
        }

        return finalizeMask(mask, width, height, options)
    }

    fun applySolid(
        pixels: IntArray,
        mask: BooleanArray,
        color: Int,
        opacity: Float = 1f,
    ) {
        val a = (opacity.coerceIn(0f, 1f) * 255f).toInt()
        for (i in mask.indices) {
            if (!mask[i]) continue
            pixels[i] = blendArgb(color, a, pixels[i])
        }
    }

    fun applyProvider(
        pixels: IntArray,
        width: Int,
        height: Int,
        mask: BooleanArray,
        opacity: Float = 1f,
        provider: (x: Int, y: Int) -> Int,
    ) {
        val a = (opacity.coerceIn(0f, 1f) * 255f).toInt()
        for (i in mask.indices) {
            if (!mask[i]) continue
            pixels[i] = blendArgb(provider(i % width, i / width), a, pixels[i])
        }
    }

    private fun finalizeMask(mask: BooleanArray, width: Int, height: Int, options: FillOptions): FillResult {
        var result = mask
        when {
            options.grow > 0 -> result = dilate(result, width, height, options.grow)
            options.grow < 0 -> result = erode(result, width, height, -options.grow)
        }
        if (options.featherEdges) result = feather(result, width, height)
        return FillResult(result, result.count { it })
    }

    private fun enqueue(index: Int, barrier: BooleanArray, visited: BooleanArray, queue: ArrayDeque<Int>) {
        if (!barrier[index] && !visited[index]) {
            visited[index] = true
            queue.add(index)
        }
    }

    private fun colorsMatch(a: Int, b: Int, tolerance: Int): Boolean {
        if (a == b) return true
        if (tolerance <= 0) return false
        val ar = (a shr 16) and 0xFF
        val ag = (a shr 8) and 0xFF
        val ab = a and 0xFF
        val br = (b shr 16) and 0xFF
        val bg = (b shr 8) and 0xFF
        val bb = b and 0xFF
        return abs(ar - br) <= tolerance && abs(ag - bg) <= tolerance && abs(ab - bb) <= tolerance
    }

    /** Abertura morfológica invertida: dilata followed by erode fecha buracos no contorno. */
    private fun closeMask(mask: BooleanArray, width: Int, height: Int, radius: Int): BooleanArray {
        val dilated = dilate(mask, width, height, radius)
        return erode(dilated, width, height, radius)
    }

    private fun dilate(mask: BooleanArray, width: Int, height: Int, radius: Int): BooleanArray {
        val out = BooleanArray(mask.size)
        for (y in 0 until height) {
            for (x in 0 until width) {
                var found = false
                val y0 = (y - radius).coerceAtLeast(0)
                val y1 = (y + radius).coerceAtMost(height - 1)
                val x0 = (x - radius).coerceAtLeast(0)
                val x1 = (x + radius).coerceAtMost(width - 1)
                outer@ for (yy in y0..y1) {
                    for (xx in x0..x1) {
                        if (mask[yy * width + xx]) {
                            found = true
                            break@outer
                        }
                    }
                }
                out[y * width + x] = found
            }
        }
        return out
    }

    private fun erode(mask: BooleanArray, width: Int, height: Int, radius: Int): BooleanArray {
        val out = BooleanArray(mask.size)
        for (y in 0 until height) {
            for (x in 0 until width) {
                var all = true
                val y0 = (y - radius).coerceAtLeast(0)
                val y1 = (y + radius).coerceAtMost(height - 1)
                val x0 = (x - radius).coerceAtLeast(0)
                val x1 = (x + radius).coerceAtMost(width - 1)
                outer@ for (yy in y0..y1) {
                    for (xx in x0..x1) {
                        if (!mask[yy * width + xx]) {
                            all = false
                            break@outer
                        }
                    }
                }
                out[y * width + x] = all
            }
        }
        return out
    }

    /** Remove ilhas de 1 pixel na borda da máscara. */
    private fun feather(mask: BooleanArray, width: Int, height: Int): BooleanArray {
        val out = mask.copyOf()
        for (y in 1 until height - 1) {
            for (x in 1 until width - 1) {
                val i = y * width + x
                if (!mask[i]) continue
                val neighbors = listOf(
                    mask[i - 1], mask[i + 1], mask[i - width], mask[i + width],
                )
                if (neighbors.count { !it } >= 3) out[i] = false
            }
        }
        return out
    }

    private fun blendArgb(src: Int, srcAlpha: Int, dst: Int): Int {
        val sa = srcAlpha / 255f
        if (sa >= 1f) return src
        val da = ((dst ushr 24) and 0xFF) / 255f
        val a = (sa + da * (1f - sa)).coerceIn(0f, 1f)
        fun ch(s: Int, d: Int) = ((s * sa + d * da * (1f - sa)) / a.coerceAtLeast(0.001f)).toInt().coerceIn(0, 255)
        return ((a * 255).toInt() shl 24) or
            (ch((src shr 16) and 0xFF, (dst shr 16) and 0xFF) shl 16) or
            (ch((src shr 8) and 0xFF, (dst shr 8) and 0xFF) shl 8) or
            ch(src and 0xFF, dst and 0xFF)
    }
}
