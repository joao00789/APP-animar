package com.atelie.studio.engine.layer

import com.atelie.studio.core.model.BlendMode
import com.atelie.studio.engine.color.ColorMath

/** Mesclagem por pixel, usada pelo compositor e pela exportação. */
object BlendMath {

    fun blend(src: Long, dst: Long, mode: BlendMode): Long {
        if (mode == BlendMode.NORMAL) return src
        val sa = ColorMath.alpha(src) / 255f
        val da = ColorMath.alpha(dst) / 255f
        if (sa == 0f) return dst
        if (da == 0f) return src

        val sr = ColorMath.red(src) / 255f
        val sg = ColorMath.green(src) / 255f
        val sb = ColorMath.blue(src) / 255f
        val dr = ColorMath.red(dst) / 255f
        val dg = ColorMath.green(dst) / 255f
        val db = ColorMath.blue(dst) / 255f

        val (rr, rg, rb) = when (mode) {
            BlendMode.MULTIPLY -> Triple(sr * dr, sg * dg, sb * db)
            BlendMode.SCREEN -> Triple(
                1f - (1f - sr) * (1f - dr),
                1f - (1f - sg) * (1f - dg),
                1f - (1f - sb) * (1f - db),
            )
            BlendMode.OVERLAY -> Triple(
                hardMix(sr, dr),
                hardMix(sg, dg),
                hardMix(sb, db),
            )
            BlendMode.ADD -> Triple(
                (sr + dr).coerceAtMost(1f),
                (sg + dg).coerceAtMost(1f),
                (sb + db).coerceAtMost(1f),
            )
            BlendMode.DARKEN -> Triple(minOf(sr, dr), minOf(sg, dg), minOf(sb, db))
            BlendMode.LIGHTEN -> Triple(maxOf(sr, dr), maxOf(sg, dg), maxOf(sb, db))
            BlendMode.NORMAL -> Triple(sr, sg, sb)
        }

        val outA = (sa + da * (1f - sa)).coerceIn(0f, 1f)
        fun compose(s: Float, d: Float, r: Float): Float {
            if (outA == 0f) return 0f
            return ((s * sa + d * da * (1f - sa) - r * da * (1f - sa)) / outA).coerceIn(0f, 1f)
        }

        return ColorMath.argb(
            (outA * 255f).toInt(),
            (compose(sr, dr, rr) * 255f).toInt(),
            (compose(sg, dg, rg) * 255f).toInt(),
            (compose(sb, db, rb) * 255f).toInt(),
        )
    }

    private fun hardMix(src: Float, dst: Float): Float =
        if (dst < 0.5f) 2f * src * dst else 1f - 2f * (1f - src) * (1f - dst)
}
