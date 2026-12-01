package com.atelie.studio

import android.os.Bundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.*
import androidx.compose.ui.graphics.Color
import com.atelie.studio.core.model.Project
import com.atelie.studio.core.storage.PaletteStore
import com.atelie.studio.core.storage.ProjectRepository
import com.atelie.studio.feature.editor.state.EditorState
import com.atelie.studio.feature.editor.ui.EditorScreen
import com.atelie.studio.feature.home.HomeScreen
import java.io.File

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val repo = ProjectRepository(File(filesDir, "atelie"))
        val paletteStore = PaletteStore(File(filesDir, "atelie/palettes"))
        setContent {
            MaterialTheme(
                colorScheme = darkColorScheme(
                    background = Color(0xFF14181D), surface = Color(0xFF1E242C),
                    primary = Color(0xFF38594E), onPrimary = Color(0xFFE8EBEF),
                    onBackground = Color(0xFFE8EBEF), onSurface = Color(0xFFE8EBEF),
                ),
            ) {
                var screen by remember { mutableStateOf("home") }
                var projects by remember { mutableStateOf(repo.list()) }
                var editorState by remember { mutableStateOf<EditorState?>(null) }

                fun refresh() { projects = repo.list() }

                if (screen == "home" || editorState == null) {
                    HomeScreen(
                        projects = projects,
                        onCreate = { name, w, h, kind ->
                            val p = repo.create(name, w, h, kind)
                            val st = EditorState(p)
                            loadPalettesInto(st, paletteStore, p.id)
                            editorState = st; screen = "editor"; refresh()
                        },
                        onOpen = { id ->
                            val loaded = repo.loadWithPixels(id)
                            if (loaded != null) {
                                val st = EditorState(loaded.project)
                                loadPalettesInto(st, paletteStore, loaded.project.id)
                                editorState = st
                                screen = "editor"
                            } else Toast.makeText(this, "Falha ao abrir projeto", Toast.LENGTH_SHORT).show()
                        },
                        onDuplicate = { id -> repo.duplicate(id); refresh() },
                        onDelete = { id -> repo.delete(id); paletteStore.deleteProjectPalettes(id); refresh() },
                        onRename = { id, name -> repo.rename(id, name); refresh() },
                    )
                } else {
                    val st = editorState!!
                    EditorScreen(
                        state = st,
                        onBack = { screen = "home"; refresh() },
                        onSave = { pixels, thumb ->
                            repo.save(st.project, pixels, thumb)
                            savePalettesFrom(st, paletteStore)
                            st.markSaved()
                            refresh()
                        },
                    )
                }
            }
        }
    }
}

private fun loadPalettesInto(st: EditorState, store: PaletteStore, projectId: String) {
    st.globalPalettes.clear(); st.globalPalettes.addAll(store.loadGlobal())
    st.projectPalettes.clear(); st.projectPalettes.addAll(store.loadProjectPalettes(projectId))
    st.swatches.clear(); st.swatches.addAll(store.loadSwatches())
    st.colorHistory.clear(); st.colorHistory.addAll(store.loadHistory().colors)
    st.activePaletteId = (st.projectPalettes + st.globalPalettes).firstOrNull()?.id
}

private fun savePalettesFrom(st: EditorState, store: PaletteStore) {
    store.saveGlobal(st.globalPalettes.toList())
    store.saveProjectPalettes(st.project.id, st.projectPalettes.toList())
    store.saveSwatches(st.swatches.toList())
    val h = com.atelie.studio.core.model.ColorHistory(); h.colors.addAll(st.colorHistory); store.saveHistory(h)
}
