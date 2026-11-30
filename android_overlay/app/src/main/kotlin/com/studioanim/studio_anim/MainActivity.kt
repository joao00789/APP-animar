package com.studioanim.studio_anim

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/** Exportação MP4 (H.264) via MediaCodec: PNGs -> NV12 -> MediaMuxer. */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(e: FlutterEngine) {
        super.configureFlutterEngine(e)
        MethodChannel(e.dartExecutor.binaryMessenger, "sanim/mp4").setMethodCallHandler { c, r ->
            if (c.method != "encode") { r.notImplemented(); return@setMethodCallHandler }
            val files = c.argument<List<String>>("files")!!
            val durs = c.argument<List<Int>>("durMs")!!
            val w = c.argument<Int>("w")!!
            val h = c.argument<Int>("h")!!
            val out = c.argument<String>("out")!!
            val br = c.argument<Int>("bitrate")!!
            thread {
                try { encode(files, durs, w, h, out, br); runOnUiThread { r.success(out) } }
                catch (t: Throwable) { runOnUiThread { r.error("ENC", t.message, null) } }
            }
        }
    }

    private fun nv12(b: Bitmap, w: Int, h: Int): ByteArray {
        val px = IntArray(w * h); b.getPixels(px, 0, w, 0, 0, w, h)
        val o = ByteArray(w * h * 3 / 2); var yi = 0; var ui = w * h
        for (j in 0 until h) for (i in 0 until w) {
            val p = px[j * w + i]; val r = (p shr 16) and 255; val g = (p shr 8) and 255; val bl = p and 255
            o[yi++] = (((66 * r + 129 * g + 25 * bl + 128) shr 8) + 16).toByte()
            if (j % 2 == 0 && i % 2 == 0) {
                o[ui++] = (((-38 * r - 74 * g + 112 * bl + 128) shr 8) + 128).toByte()
                o[ui++] = (((112 * r - 94 * g - 18 * bl + 128) shr 8) + 128).toByte()
            }
        }
        return o
    }

    private fun encode(files: List<String>, durs: List<Int>, w: Int, h: Int, out: String, br: Int) {
        val f = MediaFormat.createVideoFormat("video/avc", w, h)
        f.setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420SemiPlanar)
        f.setInteger(MediaFormat.KEY_BIT_RATE, br)
        f.setInteger(MediaFormat.KEY_FRAME_RATE, 30)
        f.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        val codec = MediaCodec.createEncoderByType("video/avc")
        codec.configure(f, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE); codec.start()
        val mux = MediaMuxer(out, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        var track = -1; var started = false; val info = MediaCodec.BufferInfo()
        fun drain(end: Boolean) {
            while (true) {
                val i = codec.dequeueOutputBuffer(info, if (end) 10000 else 0)
                if (i == MediaCodec.INFO_TRY_AGAIN_LATER) { if (!end) return }
                else if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) { track = mux.addTrack(codec.outputFormat); mux.start(); started = true }
                else if (i >= 0) {
                    val b = codec.getOutputBuffer(i)!!
                    if (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0) info.size = 0
                    if (info.size > 0 && started) { b.position(info.offset); b.limit(info.offset + info.size); mux.writeSampleData(track, b, info) }
                    codec.releaseOutputBuffer(i, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                }
            }
        }
        fun feed(data: ByteArray, pts: Long, eos: Boolean) {
            while (true) {
                val i = codec.dequeueInputBuffer(10000)
                if (i >= 0) {
                    val b = codec.getInputBuffer(i)!!; b.clear(); b.put(data)
                    codec.queueInputBuffer(i, 0, data.size, pts, if (eos) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0)
                    return
                }
                drain(false)
            }
        }
        var pts = 0L; var last = ByteArray(0)
        for ((k, p) in files.withIndex()) {
            val bmp = BitmapFactory.decodeFile(p)
            last = nv12(bmp, w, h); bmp.recycle()
            feed(last, pts, false); drain(false)
            pts += durs[k] * 1000L
        }
        feed(last, pts, true); drain(true)
        codec.stop(); codec.release(); if (started) mux.stop(); mux.release()
    }
}
