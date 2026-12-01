package com.atelie.studio.core.storage

import com.atelie.studio.core.model.Project
import com.atelie.studio.core.model.ProjectFolder
import com.atelie.studio.core.model.ProjectSummary
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.Json
import java.io.File

/** Gerenciador de arquivos de projeto, pastas, autosave e recuperação. */
class ProjectRepository(private val root: File) {

    private val json = Json { ignoreUnknownKeys = true; prettyPrint = true }
    private val projectsDir get() = File(root, "projects").also { it.mkdirs() }
    private val foldersFile get() = File(root, "folders.json")
    private val recoveryDir get() = File(root, "recovery").also { it.mkdirs() }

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
                    thumbnailPath = File(projectsDir, "thumbs/${project.id}.png")
                        .takeIf { it.exists() }?.absolutePath,
                    folderId = project.folderId,
                )
            }.getOrNull()
        }
        .sortedByDescending { it.modifiedAt }

    fun load(id: String): Project? {
        val file = File(projectsDir, "$id${ProjectArchive.EXTENSION}")
        return if (file.exists()) runCatching { ProjectArchive.loadFromFile(file) }.getOrNull() else null
    }

    fun save(project: Project) {
        project.modifiedAt = System.currentTimeMillis()
        val file = File(projectsDir, "${project.id}${ProjectArchive.EXTENSION}")
        ProjectArchive.saveToFile(file, project)
    }

    fun saveCopy(project: Project, newId: String, newName: String): Project {
        val copy = project.copy(
            id = newId,
            name = newName,
            createdAt = System.currentTimeMillis(),
            modifiedAt = System.currentTimeMillis(),
        )
        save(copy)
        return copy
    }

    fun rename(id: String, newName: String): Project? = load(id)?.let {
        it.name = newName
        save(it)
        it
    }

    fun delete(id: String): Boolean {
        val file = File(projectsDir, "$id${ProjectArchive.EXTENSION}")
        File(projectsDir, "thumbs/$id.png").delete()
        recoveryFiles(id).forEach { it.delete() }
        return file.delete()
    }

    fun folders(): List<ProjectFolder> =
        if (foldersFile.exists()) runCatching {
            json.decodeFromString(ListSerializer(ProjectFolder.serializer()), foldersFile.readText())
        }.getOrDefault(emptyList()) else emptyList()

    fun saveFolders(folders: List<ProjectFolder>) =
        foldersFile.writeText(json.encodeToString(ListSerializer(ProjectFolder.serializer()), folders))

    fun autosave(project: Project) {
        val file = File(recoveryDir, "${project.id}_autosave${ProjectArchive.EXTENSION}")
        ProjectArchive.saveToFile(file, project)
    }

    fun recoveryFiles(projectId: String): List<File> =
        recoveryDir.listFiles { f -> f.name.startsWith(projectId) }.orEmpty().toList()

    fun hasRecovery(projectId: String): Boolean = recoveryFiles(projectId).isNotEmpty()

    fun loadRecovery(projectId: String): Project? =
        recoveryFiles(projectId).firstOrNull()?.let { runCatching { ProjectArchive.loadFromFile(it) }.getOrNull() }

    fun clearRecovery(projectId: String) = recoveryFiles(projectId).forEach { it.delete() }
}
