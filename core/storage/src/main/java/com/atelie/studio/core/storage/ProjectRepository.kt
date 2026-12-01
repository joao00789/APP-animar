package com.atelie.studio.core.storage

import android.graphics.Bitmap
import com.atelie.studio.core.model.Project
import com.atelie.studio.core.model.ProjectFolder
import com.atelie.studio.core.model.ProjectKind
import com.atelie.studio.core.model.ProjectSummary
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.Json
import java.io.File

class ProjectRepository(private val root: File) {
    private val json = Json { ignoreUnknownKeys = true; prettyPrint = true; encodeDefaults = true }
    private val projectsDir get() = File(root, "projects").also { it.mkdirs() }
    private val foldersFile get() = File(root, "folders.json")
    private val recoveryDir get() = File(root, "recovery").also { it.mkdirs() }
    private val thumbsDir get() = File(projectsDir, "thumbs").also { it.mkdirs() }

    fun list(): List<ProjectSummary> = projectsDir.listFiles { f -> f.extension == "atelie" }
        .orEmpty()
        .mapNotNull { file ->
            runCatching {
                val project = ProjectArchive.loadFromFile(file)
                ProjectSummary(
                    id = project.id,
                    name = project.name,
                    kind = project.kind,
                    modifiedAt = project.modifiedAt,
                    thumbnailPath = File(thumbsDir, "${project.id}.png").takeIf { it.exists() }?.absolutePath,
                    folderId = project.folderId,
                )
            }.getOrNull()
        }
        .sortedByDescending { it.modifiedAt }

    fun load(id: String): Project? = fileFor(id).takeIf { it.exists() }?.let { runCatching { ProjectArchive.loadFromFile(it) }.getOrNull() }
    fun loadWithPixels(id: String): ProjectArchive.LoadedProject? = fileFor(id).takeIf { it.exists() }?.let { runCatching { ProjectArchive.loadFromFileWithPixels(it) }.getOrNull() }

    fun save(project: Project, pixels: Map<String, Bitmap> = emptyMap(), thumbnail: Bitmap? = null): Project {
        project.modifiedAt = System.currentTimeMillis()
        ProjectArchive.saveToFile(fileFor(project.id), project, pixels)
        thumbnail?.let { saveThumb(project.id, it) }
        return project
    }

    fun create(name: String, width: Int, height: Int, kind: ProjectKind = ProjectKind.DRAWING, fps: Int = 12): Project {
        val p = when (kind) {
            ProjectKind.DRAWING -> Project.newDrawing(name, width, height)
            ProjectKind.ANIMATION -> Project.newAnimation(name, width, height, fps)
        }
        save(p)
        return p
    }

    fun duplicate(id: String): Project? {
        val loaded = loadWithPixels(id) ?: return null
        val src = loaded.project
        val copy = src.copy(
            id = "p_${System.currentTimeMillis()}_${(0..9999).random()}",
            name = src.name + " cópia",
            createdAt = System.currentTimeMillis(),
            modifiedAt = System.currentTimeMillis(),
            layers = src.layers.map { it.copy() }.toMutableList(),
            frames = src.frames.map { f -> f.copy(layerIds = f.layerIds.toMutableList()) }.toMutableList(),
            groups = src.groups.map { it.copy() }.toMutableList(),
            paletteIds = src.paletteIds.toMutableList(),
            customBrushIds = src.customBrushIds.toMutableList(),
        )
        return save(copy, loaded.pixels)
    }

    fun rename(id: String, newName: String): Project? = loadWithPixels(id)?.let { loaded ->
        loaded.project.name = newName
        save(loaded.project, loaded.pixels)
        loaded.project
    }

    fun delete(id: String): Boolean {
        File(thumbsDir, "$id.png").delete()
        recoveryFiles(id).forEach { it.delete() }
        return fileFor(id).delete()
    }

    fun folders(): List<ProjectFolder> =
        if (foldersFile.exists()) runCatching { json.decodeFromString(ListSerializer(ProjectFolder.serializer()), foldersFile.readText()) }.getOrDefault(emptyList()) else emptyList()

    fun saveFolders(folders: List<ProjectFolder>) {
        foldersFile.parentFile?.mkdirs()
        foldersFile.writeText(json.encodeToString(ListSerializer(ProjectFolder.serializer()), folders))
    }

    fun autosave(project: Project, pixels: Map<String, Bitmap> = emptyMap()) {
        val file = File(recoveryDir, "${project.id}_autosave${ProjectArchive.EXTENSION}")
        ProjectArchive.saveToFile(file, project, pixels)
    }

    fun recoveryFiles(projectId: String): List<File> = recoveryDir.listFiles { f -> f.name.startsWith(projectId) }.orEmpty().sortedByDescending { it.lastModified() }
    fun hasRecovery(projectId: String): Boolean = recoveryFiles(projectId).isNotEmpty()
    fun loadRecovery(projectId: String): ProjectArchive.LoadedProject? = recoveryFiles(projectId).firstOrNull()?.let { runCatching { ProjectArchive.loadFromFileWithPixels(it) }.getOrNull() }
    fun clearRecovery(projectId: String) { recoveryFiles(projectId).forEach { it.delete() } }

    fun saveThumb(projectId: String, bitmap: Bitmap) {
        val f = File(thumbsDir, "$projectId.png")
        f.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 85, it) }
    }

    private fun fileFor(id: String) = File(projectsDir, "$id${ProjectArchive.EXTENSION}")
}
