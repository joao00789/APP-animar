package com.atelie.studio.engine.export

import android.graphics.Bitmap
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.nio.ByteBuffer

/** Exportação de vídeo MP4/H.264 via MediaCodec + MediaMuxer, sem bibliotecas externas. */
object Mp4Encoder {

    private const val MIME = MediaFormat.MIMETYPE_VIDEO_AVC
    private const val TIMEOUT_US = 20_000L

    fun encode(
        frames: List<Bitmap>,
        outputFile: File,
        fps: Int = 12,
        bitRate: Int = 6_000_000,
    ) {
        require(frames.isNotEmpty()) { "Pelo menos um frame é necessário" }
        val safeFps = fps.coerceIn(1, 60)
        var width = frames.first().width
        var height = frames.first().height
        if (width % 2 != 0) width--
        if (height % 2 != 0) height--

        val codec = MediaCodec.createEncoderByType(MIME)
        val capabilities = codec.codecInfo.getCapabilitiesForType(MIME)
        val colorFormat = chooseColorFormat(capabilities)
        val format = MediaFormat.createVideoFormat(MIME, width, height).apply {
            setInteger(MediaFormat.KEY_COLOR_FORMAT, colorFormat)
            setInteger(MediaFormat.KEY_BIT_RATE, bitRate)
            setInteger(MediaFormat.KEY_FRAME_RATE, safeFps)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 2)
        }

        val muxer = MediaMuxer(outputFile.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        val bufferInfo = MediaCodec.BufferInfo()
        var trackIndex = -1
        var muxerStarted = false

        try {
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()

            fun drain(endOfStream: Boolean = false) {
                while (true) {
                    when (val index = codec.dequeueOutputBuffer(bufferInfo, TIMEOUT_US)) {
                        MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                            trackIndex = muxer.addTrack(codec.outputFormat)
                            muxer.start()
                            muxerStarted = true
                        }
                        MediaCodec.INFO_OUTPUT_BUFFERS_CHANGED -> Unit
                        MediaCodec.INFO_TRY_AGAIN_LATER -> {
                            if (endOfStream) return
                            return
                        }
                        else -> {
                            if (index >= 0) {
                                if (muxerStarted && bufferInfo.size > 0) {
                                    val buffer = codec.getOutputBuffer(index) ?: return
                                    buffer.position(bufferInfo.offset)
                                    buffer.limit(bufferInfo.offset + bufferInfo.size)
                                    muxer.writeSampleData(trackIndex, buffer, bufferInfo)
                                }
                                codec.releaseOutputBuffer(index, false)
                                if (bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                            }
                        }
                    }
                }
            }

            frames.forEachIndexed { frameIndex, source ->
                val bitmap = if (source.width == width && source.height == height) {
                    source
                } else {
                    Bitmap.createScaledBitmap(source, width, height, true)
                }
                val inputIndex = codec.dequeueInputBuffer(TIMEOUT_US)
                if (inputIndex < 0) {
                    drain()
                    return@forEachIndexed
                }
                val input = codec.getInputBuffer(inputIndex) ?: return@forEachIndexed
                input.clear()
                input.put(convertToYuv(bitmap, colorFormat))
                val pts = frameIndex * 1_000_000L / safeFps
                codec.queueInputBuffer(inputIndex, 0, input.position(), pts, 0)
                drain()
            }

            val endIndex = codec.dequeueInputBuffer(TIMEOUT_US)
            if (endIndex >= 0) {
                val pts = frames.size * 1_000_000L / safeFps
                codec.queueInputBuffer(endIndex, 0, 0, pts, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
            }
            drain(endOfStream = true)
        } finally {
            try {
                if (muxerStarted) muxer.stop()
            } catch (_: Exception) {
                // muxer pode já estar parado se a codificação falhou.
            }
            muxer.release()
            codec.stop()
            codec.release()
        }
    }

    private fun chooseColorFormat(capabilities: MediaCodecInfo.CodecCapabilities): Int {
        val preferred = listOf(
            MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420SemiPlanar,
            MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Planar,
            MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible,
        )
        return preferred.firstOrNull { it in capabilities.colorFormats }
            ?: capabilities.colorFormats.firstOrNull { it != MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface }
            ?: MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420SemiPlanar
    }

    private fun convertToYuv(bitmap: Bitmap, colorFormat: Int): ByteArray {
        val width = bitmap.width
        val height = bitmap.height
        val size = width * height
        val argb = IntArray(size)
        bitmap.getPixels(argb, 0, width, 0, 0, width, height)

        val y = ByteArray(size)
        val u = ByteArray(size / 4)
        val v = ByteArray(size / 4)

        var ui = 0
        for (by in 0 until height step 2) {
            for (bx in 0 until width step 2) {
                var sumU = 0
                var sumV = 0
                for (dy in 0..1) {
                    for (dx in 0..1) {
                        val index = (by + dy) * width + (bx + dx)
                        val c = argb[index]
                        val r = (c shr 16) and 0xFF
                        val g = (c shr 8) and 0xFF
                        val b = c and 0xFF
                        y[index] = (((66 * r + 129 * g + 25 * b + 128) shr 8) + 16)
                            .coerceIn(0, 255).toByte()
                        sumU += ((-38 * r - 74 * g + 112 * b + 128) shr 8) + 128
                        sumV += ((112 * r - 94 * g - 18 * b + 128) shr 8) + 128
                    }
                }
                u[ui] = (sumU / 4).coerceIn(0, 255).toByte()
                v[ui] = (sumV / 4).coerceIn(0, 255).toByte()
                ui++
            }
        }

        return if (colorFormat == MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420SemiPlanar ||
            colorFormat == MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible
        ) {
            val nv12 = ByteArray(size + size / 2)
            System.arraycopy(y, 0, nv12, 0, size)
            for (i in 0 until size / 4) {
                nv12[size + i * 2] = u[i]
                nv12[size + i * 2 + 1] = v[i]
            }
            nv12
        } else {
            val i420 = ByteArray(size + size / 2)
            System.arraycopy(y, 0, i420, 0, size)
            System.arraycopy(u, 0, i420, size, size / 4)
            System.arraycopy(v, 0, i420, size + size / 4, size / 4)
            i420
        }
    }
}
