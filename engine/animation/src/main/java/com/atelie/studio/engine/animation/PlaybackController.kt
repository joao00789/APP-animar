package com.atelie.studio.engine.animation

import android.os.Handler
import android.os.Looper

/** Reproduz a timeline em tempo real e notifica a UI no main thread. */
class PlaybackController(
    private val timeline: Timeline,
    private val onFrame: (Int) -> Unit,
) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var thread: Thread? = null
    @Volatile var isPlaying: Boolean = false
        private set

    fun toggle() = if (isPlaying) stop() else start()

    fun start() {
        if (isPlaying) return
        isPlaying = true
        thread = Thread {
            while (isPlaying) {
                val started = System.nanoTime()
                val frame = timeline.currentIndex
                mainHandler.post { onFrame(frame) }
                timeline.next()
                val frameMs = timeline.frames.getOrNull(frame)?.durationMs
                    ?.takeIf { it > 0 }
                    ?: (1000L / timeline.fps)
                val elapsed = (System.nanoTime() - started) / 1_000_000L
                val sleep = frameMs - elapsed
                if (sleep > 0) {
                    try {
                        Thread.sleep(sleep)
                    } catch (_: InterruptedException) {
                        break
                    }
                }
            }
        }.also { it.isDaemon = true; it.start() }
    }

    fun stop() {
        isPlaying = false
        thread?.interrupt()
        thread = null
    }

    fun release() = stop()
}
