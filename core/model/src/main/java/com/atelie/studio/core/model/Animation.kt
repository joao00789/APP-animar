package com.atelie.studio.core.model

import kotlinx.serialization.Serializable

/** Um frame pertence a um projeto e referencia o conjunto de camadas daquele instante. */
@Serializable
data class Frame(
    val id: String,
    var index: Int,
    val name: String = "Frame ${index + 1}",
    val layerIds: MutableList<String> = mutableListOf(),
    val thumbnailPath: String? = null,
    val durationMs: Long = 0L,
    val tags: List<String> = emptyList(),
)

/** Configuração da casca de cebola (onion skinning). */
@Serializable
data class OnionSkinSettings(
    val enabled: Boolean = false,
    val framesBefore: Int = 2,
    val framesAfter: Int = 2,
    val opacity: Float = 0.3f,
    val tintBefore: Long = 0xFFFF6B6B,
    val tintAfter: Long = 0xFF74C0FC,
    val showOnlyKeyframes: Boolean = false,
)
