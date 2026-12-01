package com.atelie.studio.engine.export

import android.graphics.Bitmap
import java.io.ByteArrayOutputStream
import java.io.OutputStream
import java.nio.charset.StandardCharsets
import java.util.HashMap

/**
 * Codificador GIF89a puro (sem dependências externas).
 * Usa paleta global de 216 cores + índice 255 reservado para transparência,
 * LZW com códigos variáveis e extensão de loop da Netscape.
 */
object GifEncoder {

    private const val TRANSPARENT_INDEX = 255
    private const val MIN_CODE_SIZE = 8
    private const val CLEAR_CODE = 1 shl MIN_CODE_SIZE
    private const val END_CODE = CLEAR_CODE + 1

    fun encode(
        frames: List<Bitmap>,
        delaysMs: List<Int>,
        output: OutputStream,
        loop: Boolean = true,
        backgroundColor: Int = 0xFFFFFFFF.toInt(),
    ) {
        require(frames.isNotEmpty()) { "Pelo menos um frame é necessário" }
        val width = frames.first().width
        val height = frames.first().height
        val out = output.buffered()

        out.write("GIF89a".toByteArray(StandardCharsets.US_ASCII))
        writeShort(width, out)
        writeShort(height, out)
        out.write(0xF7) // GCT de 256 entradas, resolução de cor 7
        out.write(0)   // cor de fundo
        out.write(0)   // aspect ratio
        out.write(buildGlobalColorTable(backgroundColor))

        if (loop) writeNetscapeLoop(out)

        frames.forEachIndexed { index, frame ->
            val delay = delaysMs.getOrElse(index) { 100 } / 10
            writeGraphicControlExtension(out, delay.coerceIn(1, 65535))
            writeImageDescriptor(out, width, height)
            out.write(MIN_CODE_SIZE)
            writeSubBlocks(out, compressLzw(quantize(frame, width, height)))
        }
        out.write(0x3B) // trailer
        out.flush()
    }

    private fun buildGlobalColorTable(background: Int): ByteArray {
        val table = ByteArray(256 * 3)
        for (r in 0..5) {
            for (g in 0..5) {
                for (b in 0..5) {
                    val index = (r * 36 + g * 6 + b)
                    table[index * 3] = (r * 51).toByte()
                    table[index * 3 + 1] = (g * 51).toByte()
                    table[index * 3 + 2] = (b * 51).toByte()
                }
            }
        }
        // Sobrescreve o índice de transparência com a cor de fundo escolhida.
        table[TRANSPARENT_INDEX * 3] = ((background shr 16) and 0xFF).toByte()
        table[TRANSPARENT_INDEX * 3 + 1] = ((background shr 8) and 0xFF).toByte()
        table[TRANSPARENT_INDEX * 3 + 2] = (background and 0xFF).toByte()
        for (i in 216 until 255) {
            val gray = ((i - 216) * 8).coerceAtMost(255)
            table[i * 3] = gray.toByte()
            table[i * 3 + 1] = gray.toByte()
            table[i * 3 + 2] = gray.toByte()
        }
        return table
    }

    private fun quantize(bitmap: Bitmap, width: Int, height: Int): ByteArray {
        val pixels = IntArray(width * height)
        bitmap.getPixels(pixels, 0, width, 0, 0, width, height)
        val out = ByteArray(pixels.size)
        for (i in pixels.indices) {
            val c = pixels[i]
            if (((c ushr 24) and 0xFF) < 128) {
                out[i] = TRANSPARENT_INDEX.toByte()
            } else {
                val r = ((c shr 16) and 0xFF) / 43
                val g = ((c shr 8) and 0xFF) / 43
                val b = (c and 0xFF) / 43
                out[i] = (r * 36 + g * 6 + b).toByte()
            }
        }
        return out
    }

    private fun compressLzw(indices: ByteArray): ByteArray {
        val bitStream = ByteArrayOutputStream(indices.size / 2 + 128)
        var bitBuffer = 0
        var bitCount = 0
        var codeSize = MIN_CODE_SIZE + 1
        var maxCode = (1 shl codeSize) - 1
        var nextCode = END_CODE + 1
        val dictionary = HashMap<Int, Int>()

        fun writeCode(code: Int) {
            bitBuffer = bitBuffer or (code shl bitCount)
            bitCount += codeSize
            while (bitCount >= 8) {
                bitStream.write(bitBuffer and 0xFF)
                bitBuffer = bitBuffer shr 8
                bitCount -= 8
            }
        }

        fun resetDictionary() {
            dictionary.clear()
            nextCode = END_CODE + 1
            codeSize = MIN_CODE_SIZE + 1
            maxCode = (1 shl codeSize) - 1
        }

        writeCode(CLEAR_CODE)
        if (indices.isEmpty()) {
            writeCode(END_CODE)
        } else {
            var prefix = indices[0].toInt() and 0xFF
            for (i in 1 until indices.size) {
                val k = indices[i].toInt() and 0xFF
                val key = (prefix shl 8) or k
                val existing = dictionary[key]
                if (existing != null) {
                    prefix = existing
                } else {
                    writeCode(prefix)
                    if (nextCode < 4096) {
                        dictionary[key] = nextCode
                        nextCode++
                        if (nextCode > maxCode && codeSize < 12) {
                            codeSize++
                            maxCode = (1 shl codeSize) - 1
                        }
                    } else {
                        writeCode(CLEAR_CODE)
                        resetDictionary()
                    }
                    prefix = k
                }
            }
            writeCode(prefix)
            writeCode(END_CODE)
        }
        if (bitCount > 0) bitStream.write(bitBuffer and 0xFF)
        return bitStream.toByteArray()
    }

    private fun writeSubBlocks(out: OutputStream, data: ByteArray) {
        var offset = 0
        while (offset < data.size) {
            val size = minOf(255, data.size - offset)
            out.write(size)
            out.write(data, offset, size)
            offset += size
        }
        out.write(0)
    }

    private fun writeNetscapeLoop(out: OutputStream) {
        out.write(0x21)
        out.write(0xFF)
        out.write(0x0B)
        out.write("NETSCAPE2.0".toByteArray(StandardCharsets.US_ASCII))
        out.write(0x03)
        out.write(0x01)
        writeShort(0, out) // loop infinito
        out.write(0x00)
    }

    private fun writeGraphicControlExtension(out: OutputStream, delayHundredths: Int) {
        out.write(0x21)
        out.write(0xF9)
        out.write(0x04)
        out.write(0x09) // disposal = 2 (restaura fundo), transparência ativa
        writeShort(delayHundredths, out)
        out.write(TRANSPARENT_INDEX)
        out.write(0x00)
    }

    private fun writeImageDescriptor(out: OutputStream, width: Int, height: Int) {
        out.write(0x2C)
        writeShort(0, out)
        writeShort(0, out)
        writeShort(width, out)
        writeShort(height, out)
        out.write(0x00)
    }

    private fun writeShort(value: Int, out: OutputStream) {
        out.write(value and 0xFF)
        out.write((value shr 8) and 0xFF)
    }
}
