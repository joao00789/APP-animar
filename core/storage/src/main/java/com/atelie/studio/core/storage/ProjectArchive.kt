package com.atelie.studio.core.storage

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import com.atelie.studio.core.model.Project
import kotlinx.serialization.json.Json
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.io.OutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

object ProjectArchive {
    const val EXTENSION = ".atelie"
    private const val MANIFEST = "project.json"
    private const val PIXELS_DIR = "pixels/"
    private const val THUMBS_DIR = "thumbs/"
    private val json = Json { prettyPrint = true; ignoreUnknownKeys = true; encodeDefaults = true }

    data class LoadedProject(val project: Project, val pixels: Map<String, Bitmap>)

    fun save(
        project: Project,
        output: OutputStream,
        pixels: Map<String, Bitmap> = emptyMap(),
        thumbnails: Map<String, Bitmap> = emptyMap(),
    ) {
        ZipOutputStream(output.buffered()).use { zip ->
            zip.putNextEntry(ZipEntry(MANIFEST))
            zip.write(json.encodeToString(Project.serializer(), project).toByteArray(Charsets.UTF_8))
            zip.closeEntry()

            pixels.forEach { (name, bitmap) ->
                zip.putNextEntry(ZipEntry(PIXELS_DIR + name.sanitize() + ".png"))
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, zip)
                zip.closeEntry()
            }
            thumbnails.forEach { (name, bitmap) ->
                zip.putNextEntry(ZipEntry(THUMBS_DIR + name.sanitize() + ".png"))
                bitmap.compress(Bitmap.CompressFormat.PNG, 85, zip)
                zip.closeEntry()
            }
        }
    }

    fun saveToFile(file: File, project: Project, pixels: Map<String, Bitmap> = emptyMap()): Project {
        project.modifiedAt = System.currentTimeMillis()
        file.parentFile?.mkdirs()
        FileOutputStream(file).use { save(project, it, pixels) }
        return project
    }

    fun load(input: InputStream): Project = loadWithPixels(input).project

    fun loadWithPixels(input: InputStream): LoadedProject {
        var manifest: String? = null
        val pixels = mutableMapOf<String, Bitmap>()
        ZipInputStream(input.buffered()).use { zip ->
            var entry = zip.nextEntry
            while (entry != null) {
                if (!entry.isDirectory) {
                    when {
                        entry.name == MANIFEST -> manifest = zip.readBytes().toString(Charsets.UTF_8)
                        entry.name.startsWith(PIXELS_DIR) && entry.name.endsWith(".png") -> {
                            val key = entry.name.removePrefix(PIXELS_DIR).removeSuffix(".png")
                            val bytes = zip.readBytes()
                            BitmapFactory.decodeByteArray(bytes, 0, bytes.size)?.let { pixels[key] = it }
                        }
                    }
                }
                zip.closeEntry()
                entry = zip.nextEntry
            }
        }
        val project = manifest?.let { json.decodeFromString(Project.serializer(), it) }
            ?: error("Arquivo .atelie sem manifesto válido")
        return LoadedProject(project, pixels)
    }

    fun loadFromFile(file: File): Project = file.inputStream().use { load(it) }
    fun loadFromFileWithPixels(file: File): LoadedProject = file.inputStream().use { loadWithPixels(it) }

    private fun String.sanitize(): String = replace(Regex("[^A-Za-z0-9_.-]"), "_")
}
