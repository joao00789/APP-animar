package com.atelie.studio.core.storage

import com.atelie.studio.core.model.ColorHistory
import com.atelie.studio.core.model.Palette
import com.atelie.studio.core.model.PaletteScope
import com.atelie.studio.core.model.SwatchCollection
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.Json
import java.io.File
import java.io.InputStream
import java.io.OutputStream

/**
 * Persistência separada para paletas globais, paletas por projeto, swatches e histórico.
 * Swatches e histórico são independentes das paletas personalizadas.
 */
class PaletteStore(private val root: File) {

    private val json = Json { prettyPrint = true; ignoreUnknownKeys = true }
    private val globalFile get() = File(root, "global_palettes.json")
    private val swatchesFile get() = File(root, "swatches.json")
    private val historyFile get() = File(root, "color_history.json")
    private val projectDir get() = File(root, "project_palettes")

    init {
        root.mkdirs()
        projectDir.mkdirs()
    }

    fun loadGlobal(): List<Palette> = read(globalFile, Palette.serializer())

    fun saveGlobal(palettes: List<Palette>) = write(globalFile, Palette.serializer(), palettes)

    fun loadProjectPalettes(projectId: String): List<Palette> =
        read(projectFile(projectId), Palette.serializer())

    fun saveProjectPalettes(projectId: String, palettes: List<Palette>) =
        write(projectFile(projectId), Palette.serializer(), palettes)

    fun deleteProjectPalettes(projectId: String) = projectFile(projectId).delete()

    fun loadSwatches(): List<SwatchCollection> =
        read(swatchesFile, SwatchCollection.serializer())

    fun saveSwatches(collections: List<SwatchCollection>) =
        write(swatchesFile, SwatchCollection.serializer(), collections)

    fun loadHistory(): ColorHistory =
        if (historyFile.exists()) json.decodeFromString(ColorHistory.serializer(), historyFile.readText())
        else ColorHistory()

    fun saveHistory(history: ColorHistory) =
        historyFile.writeText(json.encodeToString(ColorHistory.serializer(), history))

    fun exportPalette(palette: Palette, output: OutputStream) {
        output.write(json.encodeToString(Palette.serializer(), palette).toByteArray(Charsets.UTF_8))
    }

    fun importPalette(input: InputStream): Palette? = runCatching {
        json.decodeFromString(Palette.serializer(), input.readBytes().toString(Charsets.UTF_8))
    }.getOrNull()

    fun importPaletteText(text: String): Palette? = runCatching {
        json.decodeFromString(Palette.serializer(), text)
    }.getOrNull()

    fun allPalettes(projectId: String?): List<Palette> =
        loadGlobal() + (projectId?.let { loadProjectPalettes(it) } ?: emptyList())

    fun moveToProject(paletteId: String, projectId: String): Palette? {
        val global = loadGlobal().toMutableList()
        val palette = global.firstOrNull { it.id == paletteId } ?: return null
        global.remove(palette)
        palette.scope = PaletteScope.PROJECT
        palette.projectId = projectId
        val project = loadProjectPalettes(projectId).toMutableList()
        project += palette
        saveGlobal(global)
        saveProjectPalettes(projectId, project)
        return palette
    }

    fun moveToGlobal(paletteId: String, projectId: String): Palette? {
        val project = loadProjectPalettes(projectId).toMutableList()
        val palette = project.firstOrNull { it.id == paletteId } ?: return null
        project.remove(palette)
        palette.scope = PaletteScope.GLOBAL
        palette.projectId = null
        val global = loadGlobal().toMutableList()
        global += palette
        saveProjectPalettes(projectId, project)
        saveGlobal(global)
        return palette
    }

    private fun projectFile(projectId: String) = File(projectDir, "$projectId.json")

    private fun <T> read(file: File, serializer: kotlinx.serialization.KSerializer<T>): List<T> =
        if (file.exists()) runCatching {
            json.decodeFromString(ListSerializer(serializer), file.readText())
        }.getOrDefault(emptyList()) else emptyList()

    private fun <T> write(file: File, serializer: kotlinx.serialization.KSerializer<T>, value: List<T>) {
        file.parentFile?.mkdirs()
        file.writeText(json.encodeToString(ListSerializer(serializer), value))
    }
}
