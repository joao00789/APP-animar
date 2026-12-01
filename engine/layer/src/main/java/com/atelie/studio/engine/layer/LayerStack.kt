package com.atelie.studio.engine.layer

import com.atelie.studio.core.model.BlendMode
import com.atelie.studio.core.model.Layer

/** Pilha de camadas. A lista é mantida de baixo para cima (índice 0 = fundo). */
class LayerStack(initial: List<Layer> = emptyList()) {

    private val layers: MutableList<Layer> = initial.toMutableList()

    val all: List<Layer> get() = layers.toList()

    val count: Int get() = layers.size

    fun add(layer: Layer, index: Int = layers.size): Layer {
        val target = index.coerceIn(0, layers.size)
        layers.add(target, layer)
        return layer
    }

    fun remove(id: String): Layer? = layers.firstOrNull { it.id == id }?.also { layers.remove(it) }

    fun find(id: String): Layer? = layers.firstOrNull { it.id == id }

    fun active(): Layer? = layers.lastOrNull { it.visible && !it.locked }

    fun setVisibility(id: String, visible: Boolean) {
        find(id)?.visible = visible
    }

    fun setLocked(id: String, locked: Boolean) {
        find(id)?.locked = locked
    }

    fun setOpacity(id: String, opacity: Float) {
        find(id)?.opacity = opacity.coerceIn(0f, 1f)
    }

    fun setBlendMode(id: String, mode: BlendMode) {
        find(id)?.blendMode = mode
    }

    fun rename(id: String, name: String) {
        find(id)?.name = name
    }

    fun move(fromIndex: Int, toIndex: Int) {
        if (fromIndex !in layers.indices || toIndex !in layers.indices) return
        val layer = layers.removeAt(fromIndex)
        layers.add(toIndex.coerceIn(0, layers.size), layer)
    }

    fun duplicate(id: String, newId: String): Layer? {
        val source = find(id) ?: return null
        val copy = source.copy(
            id = newId,
            name = "${source.name} cópia",
            pixelPath = null,
            thumbnailPath = null,
        )
        val index = layers.indexOf(source)
        layers.add(index + 1, copy)
        return copy
    }

    /** Mescla a camada indicada com a imediatamente inferior. */
    fun mergeDown(id: String): Layer? {
        val layer = find(id) ?: return null
        val index = layers.indexOf(layer)
        if (index == 0) return layer
        val below = layers[index - 1]
        below.opacity = 1f
        below.blendMode = BlendMode.NORMAL
        layers.removeAt(index)
        return below
    }

    fun group(ids: List<String>, groupId: String, groupName: String): List<Layer> {
        val affected = layers.filter { it.id in ids }
        affected.forEach { it.groupId = groupId }
        return affected
    }

    fun replaceAll(newLayers: List<Layer>) {
        layers.clear()
        layers.addAll(newLayers)
    }

    fun visibleTopToBottom(): List<Layer> = layers.asReversed().filter { it.visible }
}
