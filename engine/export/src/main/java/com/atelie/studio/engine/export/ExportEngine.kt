package com.atelie.studio.engine.export

import android.graphics.Bitmap
import java.io.File
import java.io.FileOutputStream

enum class ExportFormat {
    GIF,
    MP4,
    PNG_SEQUENCE,
    SINGLE_PNG,
}

data class ExportOptions(
    val format: ExportFormat,
    val fps: Int = 12,
    val scale: Float = 1f,
    val quality: Int = 90,
    val transparentBackground: Boolean = true,
    val loop: Boolean = true,
)

data class ExportProgress(
    val current: Int,
    val total: Int,
    val message: String,
)

object ExportEngine {

    fun export(
        frames: List<Bitmap>,
        options: ExportOptions,
        outputFile: File,
        onProgress: (ExportProgress) -> Unit = {},
    ): File {
        val prepared = frames.mapIndexed { index, bitmap ->
            onProgress(ExportProgress(index, frames.size, "Preparando frame ${index + 1}"))
            if (options.scale == 1f) bitmap
            else Bitmap.createScaledBitmap(
                bitmap,
                maxOf(1, (bitmap.width * options.scale).toInt()),
                maxOf(1, (bitmap.height * options.scale).toInt()),
                true,
            )
        }

        when (options.format) {
            ExportFormat.GIF -> {
                val delays = prepared.map { 1000 / options.fps.coerceIn(1, 60) }
                FileOutputStream(outputFile).use { out ->
                    GifEncoder.encode(prepared, delays, out, options.loop)
                }
            }
            ExportFormat.MP4 -> Mp4Encoder.encode(prepared, outputFile, options.fps)
            ExportFormat.PNG_SEQUENCE -> outputFile.mkdirs().let {
                prepared.forEachIndexed { index, bitmap ->
                    val frameFile = File(outputFile, "frame_%04d.png".format(index))
                    FileOutputStream(frameFile).use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
                    onProgress(ExportProgress(index + 1, prepared.size, "PNG ${index + 1}"))
                }
            }
            ExportFormat.SINGLE_PNG -> FileOutputStream(outputFile).use {
                prepared.first().compress(Bitmap.CompressFormat.PNG, 100, it)
            }
        }
        onProgress(ExportProgress(prepared.size, prepared.size, "Exportação concluída"))
        return outputFile
    }
}
