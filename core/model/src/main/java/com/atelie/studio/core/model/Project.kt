package com.atelie.studio.core.model

import kotlinx.serialization.Serializable

@Serializable
enum class ProjectKind {
    DRAWING,
    ANIMATION,
}

@Serializable
data class Project(
    val id: String,
    var name: String,
    var kind: ProjectKind = ProjectKind.DRAWING,
    val width: Int = 1080,
    val height: Int = 1920,
    var fps: Int = 12,
    var loop: Boolean = true,
    var backgroundColor: Long = 0xFFFFFFFF,
    var createdAt: Long = System.currentTimeMillis(),
    var modifiedAt: Long = System.currentTimeMillis(),
    var folderId: String? = null,
    val layers: MutableList<Layer> = mutableListOf(),
    val frames: MutableList<Frame> = mutableListOf(),
    val groups: MutableList<LayerGroup> = mutableListOf(),
    val paletteIds: MutableList<String> = mutableListOf(),
    val customBrushIds: MutableList<String> = mutableListOf(),
    val onionSkin: OnionSkinSettings = OnionSkinSettings(),
) {
    companion object {
        fun newDrawing(name: String, width: Int, height: Int): Project = Project(
            id = "p_${System.currentTimeMillis()}_${(0..9999).random()}",
            name = name,
            kind = ProjectKind.DRAWING,
            width = width,
            height = height,
        ).also { project ->
            val layerId = "l_base"
            project.layers += Layer(id = layerId, name = "Camada 1")
            project.frames += Frame(id = "f_0", index = 0, layerIds = mutableListOf(layerId))
        }

        fun newAnimation(name: String, width: Int, height: Int, fps: Int): Project =
            newDrawing(name, width, height).copy(
                id = "p_${System.currentTimeMillis()}_${(0..9999).random()}",
                kind = ProjectKind.ANIMATION,
                fps = fps,
            )
    }
}

@Serializable
data class ProjectFolder(
    val id: String,
    var name: String,
    val createdAt: Long = System.currentTimeMillis(),
)

@Serializable
data class ProjectSummary(
    val id: String,
    val name: String,
    val kind: ProjectKind,
    val modifiedAt: Long,
    val thumbnailPath: String?,
    val folderId: String?,
)
