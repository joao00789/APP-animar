package com.atelie.studio.engine.animation

import com.atelie.studio.core.model.Frame
import com.atelie.studio.core.model.Project

/** Controlador lógico da timeline, independente da UI. */
class Timeline(private val project: Project) {

    var currentIndex: Int = 0
        private set
    val frames: List<Frame> get() = project.frames
    val frameCount: Int get() = project.frames.size
    val fps: Int get() = project.fps.coerceIn(1, 60)
    val loop: Boolean get() = project.loop

    fun setFps(value: Int) {
        project.fps = value.coerceIn(1, 60)
    }

    fun setLoop(value: Boolean) {
        project.loop = value
    }

    fun select(index: Int): Boolean {
        if (index !in project.frames.indices) return false
        currentIndex = index
        return true
    }

    fun next(): Int {
        currentIndex = if (currentIndex < project.frames.lastIndex) currentIndex + 1 else if (loop) 0 else currentIndex
        return currentIndex
    }

    fun previous(): Int {
        currentIndex = if (currentIndex > 0) currentIndex - 1 else if (loop) project.frames.lastIndex else 0
        return currentIndex
    }

    fun addEmptyFrame(atIndex: Int = currentIndex + 1): Frame {
        val index = atIndex.coerceIn(0, project.frames.size)
        val frame = Frame(
            id = "f_${System.currentTimeMillis()}_${(0..999).random()}",
            index = index,
            layerIds = project.layers.map { it.id }.toMutableList(),
        )
        project.frames.add(index, frame)
        reindex()
        currentIndex = index
        return frame
    }

    fun duplicateFrame(index: Int = currentIndex): Frame? {
        val source = project.frames.getOrNull(index) ?: return null
        val copy = source.copy(
            id = "f_${System.currentTimeMillis()}_${(0..999).random()}",
            index = index + 1,
            name = "${source.name} cópia",
            thumbnailPath = null,
        )
        project.frames.add(index + 1, copy)
        reindex()
        currentIndex = index + 1
        return copy
    }

    fun deleteFrame(index: Int = currentIndex): Boolean {
        if (project.frames.size <= 1) return false
        val removed = project.frames.removeAt(index.coerceIn(0, project.frames.lastIndex))
        reindex()
        currentIndex = currentIndex.coerceAtMost(project.frames.lastIndex)
        return removed != null
    }

    fun moveFrame(from: Int, to: Int) {
        if (from !in project.frames.indices) return
        val frame = project.frames.removeAt(from)
        project.frames.add(to.coerceIn(0, project.frames.size), frame)
        reindex()
        currentIndex = to.coerceIn(0, project.frames.lastIndex)
    }

    fun setRangeDuration(start: Int, end: Int, durationMs: Long) {
        for (i in start..end) {
            project.frames.getOrNull(i)?.let { frame ->
                project.frames[i] = frame.copy(durationMs = durationMs)
            }
        }
    }

    private fun reindex() {
        project.frames.forEachIndexed { index, frame -> frame.index = index }
    }
}
