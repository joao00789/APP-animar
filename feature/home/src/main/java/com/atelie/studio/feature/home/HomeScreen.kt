package com.atelie.studio.feature.home

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.atelie.studio.core.model.ProjectKind
import com.atelie.studio.core.model.ProjectSummary
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

private val Bg = Color(0xFF11151A)
private val Surface = Color(0xFF1C222B)
private val Surface2 = Color(0xFF27313D)
private val StrokeC = Color(0xFF364253)
private val Accent = Color(0xFF3D6B5C)
private val Text = Color(0xFFE7EDF3)
private val Muted = Color(0xFF95A3B1)

@Composable
fun HomeScreen(
    projects: List<ProjectSummary>,
    onCreate: (String, Int, Int, ProjectKind) -> Unit,
    onOpen: (String) -> Unit,
    onDuplicate: (String) -> Unit,
    onDelete: (String) -> Unit,
    onRename: (String, String) -> Unit,
) {
    var showNew by remember { mutableStateOf(false) }
    var renameId by remember { mutableStateOf<String?>(null) }
    var renameName by remember { mutableStateOf("") }

    Column(Modifier.fillMaxSize().background(Bg).statusBarsPadding().navigationBarsPadding().padding(16.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text("Ateliê Studio", color = Text, fontSize = 28.sp)
                Text("Projetos locais", color = Muted, fontSize = 13.sp)
            }
            Button(onClick = { showNew = true }, colors = ButtonDefaults.buttonColors(containerColor = Accent)) { Text("Novo projeto") }
        }
        Spacer(Modifier.height(16.dp))
        if (projects.isEmpty()) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text("Nenhum projeto ainda. Crie seu primeiro desenho.", color = Muted)
            }
        } else {
            LazyColumn(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                items(projects, key = { it.id }) { p ->
                    ProjectCard(p,
                        onOpen = { onOpen(p.id) },
                        onDuplicate = { onDuplicate(p.id) },
                        onDelete = { onDelete(p.id) },
                        onRename = { renameId = p.id; renameName = p.name },
                    )
                }
            }
        }
    }

    if (showNew) NewProjectDialog(onDismiss = { showNew = false }, onCreate = { n,w,h,k -> showNew = false; onCreate(n,w,h,k) })
    if (renameId != null) {
        AlertDialog(
            onDismissRequest = { renameId = null },
            confirmButton = { TextButton(onClick = { onRename(renameId!!, renameName.ifBlank { "Projeto" }); renameId = null }) { Text("Salvar") } },
            dismissButton = { TextButton(onClick = { renameId = null }) { Text("Cancelar") } },
            title = { Text("Renomear projeto") },
            text = { OutlinedTextField(value = renameName, onValueChange = { renameName = it }, singleLine = true) }
        )
    }
}

@Composable
private fun ProjectCard(p: ProjectSummary, onOpen: () -> Unit, onDuplicate: () -> Unit, onDelete: () -> Unit, onRename: () -> Unit) {
    val fmt = remember { SimpleDateFormat("dd/MM/yyyy HH:mm", Locale.getDefault()) }
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(Surface).border(1.dp, StrokeC, RoundedCornerShape(16.dp)).clickable(onClick = onOpen).padding(14.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(p.name, color = Text, fontSize = 16.sp)
                Text(if (p.kind == ProjectKind.ANIMATION) "Animação" else "Desenho", color = Muted, fontSize = 12.sp)
                Text("Editado: ${fmt.format(Date(p.modifiedAt))}", color = Muted, fontSize = 11.sp)
            }
        }
        Spacer(Modifier.height(10.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            SmallBtn("Abrir", Accent, onOpen)
            SmallBtn("Renomear", Surface2, onRename)
            SmallBtn("Duplicar", Surface2, onDuplicate)
            SmallBtn("Excluir", Color(0xFF5A3035), onDelete)
        }
    }
}

@Composable private fun SmallBtn(label: String, color: Color, onClick: () -> Unit) {
    Box(Modifier.clip(RoundedCornerShape(10.dp)).background(color).clickable(onClick = onClick).padding(horizontal = 10.dp, vertical = 8.dp)) {
        Text(label, color = Text, fontSize = 12.sp)
    }
}

@Composable
private fun NewProjectDialog(onDismiss: () -> Unit, onCreate: (String, Int, Int, ProjectKind) -> Unit) {
    var name by remember { mutableStateOf("Novo projeto") }
    var width by remember { mutableStateOf("720") }
    var height by remember { mutableStateOf("1280") }
    var kind by remember { mutableStateOf(ProjectKind.DRAWING) }
    AlertDialog(
        onDismissRequest = onDismiss,
        confirmButton = { TextButton(onClick = { onCreate(name.ifBlank { "Projeto" }, width.toIntOrNull()?.coerceIn(64,4096) ?: 720, height.toIntOrNull()?.coerceIn(64,4096) ?: 1280, kind) }) { Text("Criar") } },
        dismissButton = { TextButton(onClick = onDismiss) { Text("Cancelar") } },
        title = { Text("Novo projeto") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Nome") }, singleLine = true)
                OutlinedTextField(value = width, onValueChange = { width = it.filter(Char::isDigit) }, label = { Text("Largura") }, singleLine = true)
                OutlinedTextField(value = height, onValueChange = { height = it.filter(Char::isDigit) }, label = { Text("Altura") }, singleLine = true)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    SmallBtn("Desenho", if (kind==ProjectKind.DRAWING) Accent else Surface2) { kind = ProjectKind.DRAWING }
                    SmallBtn("Animação", if (kind==ProjectKind.ANIMATION) Accent else Surface2) { kind = ProjectKind.ANIMATION }
                }
            }
        }
    )
}
