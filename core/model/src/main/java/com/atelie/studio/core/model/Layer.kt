package com.atelie.studio.core.model

import kotlinx.serialization.Serializable

/** Modos de mesclagem suportados pelo compositor de camadas. */
@Serializable
enum class BlendMode {
    NORMAL,
    MULTIPLY,
    SCREEN,
    OVERLAY,
    ADD,
    DARKEN,
    LIGHTEN,
}

/**
 * Camada de um frame. Os pixels ficam em arquivos separados dentro do container do projeto;
 * aqui ficam apenas metadados e referências.
 */
@Serializable
data class Layer(
    val id: String,
    var name: String,
    var visible: Boolean = true,
    var locked: Boolean = false,
    var opacity: Float = 1f,
    var blendMode: BlendMode = BlendMode.NORMAL,
    var thumbnailPath: String? = null,
    var pixelPath: String? = null,
    var groupId: String? = null,
)

@Serializable
data class LayerGroup(
    val id: String,
    var name: String,
    var collapsed: Boolean = false,
    var visible: Boolean = true,
)
