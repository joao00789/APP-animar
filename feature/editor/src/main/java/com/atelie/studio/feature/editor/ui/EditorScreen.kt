package com.atelie.studio.feature.editor.ui

import android.graphics.Bitmap
import android.view.ViewGroup
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import com.atelie.studio.core.model.*
import com.atelie.studio.engine.brush.BrushCatalog
import com.atelie.studio.engine.color.ColorMath
import com.atelie.studio.engine.color.Hsv
import com.atelie.studio.engine.color.PaletteHarmony
import com.atelie.studio.feature.editor.canvas.DrawingView
import com.atelie.studio.feature.editor.state.*
import java.io.File
import kotlin.math.*

private val Bg = Color(0xFF11151A)
private val Surface = Color(0xFF1C222B)
private val Surface2 = Color(0xFF27313D)
private val StrokeC = Color(0xFF364253)
private val Accent = Color(0xFF3D6B5C)
private val Text = Color(0xFFE7EDF3)
private val Muted = Color(0xFF95A3B1)

@Composable
fun EditorScreen(state: EditorState, onBack: () -> Unit = {}, onSave: (Map<String, Bitmap>, Bitmap?) -> Unit = { _, _ -> }) {
    val context = LocalContext.current
    val drawingRef = remember { mutableStateOf<DrawingView?>(null) }
    LaunchedEffect(state.isPlaying, state.project.fps, state.currentFrameIndex) {
        if (state.isPlaying && state.project.frames.isNotEmpty()) {
            kotlinx.coroutines.delay((1000f / state.project.fps.coerceAtLeast(1)).toLong())
            state.currentFrameIndex = (state.currentFrameIndex + 1) % state.project.frames.size
            drawingRef.value?.renderComposite()
        }
    }
    Column(modifier = Modifier.fillMaxSize().background(Bg).statusBarsPadding().navigationBarsPadding()) {
        TopBar(state, onBack, onSave, drawingRef.value)
        Box(modifier = Modifier.weight(1f).fillMaxWidth().padding(horizontal = 8.dp, vertical = 4.dp)) {
            Box(modifier = Modifier.fillMaxSize().clip(RoundedCornerShape(18.dp)).background(Color(0xFF0F1318))) {
                AndroidView(
                    modifier = Modifier.fillMaxSize(),
                    factory = { ctx -> DrawingView(ctx).apply { layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT); bind(state); renderComposite(); drawingRef.value = this } },
                    update = { view -> view.bind(state); view.consumeCommands(state.undoTick, state.redoTick, state.clearTick); view.renderComposite(); drawingRef.value = view }
                )
            }
            if (state.activePanel != EditorPanel.NONE) { PanelSheet(state, drawingRef.value, Modifier.align(Alignment.BottomCenter).padding(8.dp), onSave) }
        }
        BottomBar(state)
    }
}

@Composable
private fun TopBar(state: EditorState, onBack: () -> Unit, onSave: (Map<String, Bitmap>, Bitmap?) -> Unit, view: DrawingView?) {
    Row(Modifier.fillMaxWidth().padding(horizontal = 10.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        ToolChip("Projetos") { onBack() }
        Spacer(Modifier.width(8.dp))
        Column(Modifier.weight(1f)) {
            Text(state.project.name, color = Text, fontSize = 16.sp, maxLines = 1)
            Text("${state.project.width}x${state.project.height} • ${if (state.project.kind==ProjectKind.ANIMATION) "Animação" else "Desenho"}${if (state.dirty) " • não salvo" else ""}", color = Muted, fontSize = 11.sp)
        }
        ToolChip("Salvar") { val thumb = view?.exportComposite(state.currentFrameIndex); onSave(view?.exportAllPixels() ?: emptyMap(), thumb); thumb?.recycle() }
        Spacer(Modifier.width(6.dp))
        ToolChip("↶", enabled = state.canUndo) { state.undoTick++ }
        Spacer(Modifier.width(6.dp))
        ToolChip("↷", enabled = state.canRedo) { state.redoTick++ }
    }
}

@Composable private fun ToolChip(label: String, enabled: Boolean = true, onClick: () -> Unit) {
    Box(Modifier.clip(RoundedCornerShape(10.dp)).background(if (enabled) Surface2 else Surface2.copy(alpha=.35f)).border(1.dp, if (enabled) StrokeC else StrokeC.copy(alpha=.4f), RoundedCornerShape(10.dp)).clickable(enabled=enabled, onClick=onClick).padding(horizontal=10.dp, vertical=8.dp)) { Text(label, color = if (enabled) Text else Muted, fontSize = 12.sp) }
}

@Composable
private fun BottomBar(state: EditorState) {
    Column(Modifier.fillMaxWidth().padding(horizontal=10.dp, vertical=8.dp).clip(RoundedCornerShape(20.dp)).background(Surface).border(1.dp, StrokeC, RoundedCornerShape(20.dp)).padding(10.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            PanelButton("Pincel", state.tool==Tool.BRUSH) { state.tool = Tool.BRUSH; toggle(state, EditorPanel.BRUSHES) }
            PanelButton("Cores", state.activePanel==EditorPanel.COLORS) { toggle(state, EditorPanel.COLORS) }
            PanelButton("Balde", state.tool==Tool.BUCKET) { state.tool = Tool.BUCKET; state.activePanel = EditorPanel.NONE }
            PanelButton("Borracha", state.tool==Tool.ERASER) { state.tool = Tool.ERASER; state.activePanel = EditorPanel.NONE }
        }
        Spacer(Modifier.height(8.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            PanelButton("Camadas", state.activePanel==EditorPanel.LAYERS) { toggle(state, EditorPanel.LAYERS) }
            PanelButton("Paletas", state.activePanel==EditorPanel.PALETTES) { toggle(state, EditorPanel.PALETTES) }
            PanelButton("Animação", state.activePanel==EditorPanel.ANIMATION) { toggle(state, EditorPanel.ANIMATION) }
            PanelButton("Projeto", state.activePanel==EditorPanel.PROJECT) { toggle(state, EditorPanel.PROJECT) }
            Spacer(Modifier.weight(1f))
            Box(Modifier.size(34.dp).clip(CircleShape).background(Color(state.activeColor)).border(1.dp, Color(0x88FFFFFF), CircleShape).clickable { toggle(state, EditorPanel.COLORS) })
        }
        Spacer(Modifier.height(4.dp))
        Text(state.statusMessage ?: "2 dedos: mover/zoom • 1 dedo: desenhar", color = Muted, fontSize = 11.sp)
    }
}

@Composable private fun PanelButton(label:String, active:Boolean, onClick:()->Unit) { Box(Modifier.clip(RoundedCornerShape(12.dp)).background(if(active) Accent else Surface2).clickable(onClick=onClick).padding(horizontal=12.dp, vertical=9.dp)) { Text(label, color=Text, fontSize=12.sp) } }
private fun toggle(state: EditorState, panel: EditorPanel) { state.activePanel = if (state.activePanel==panel) EditorPanel.NONE else panel }

@Composable
private fun PanelSheet(state: EditorState, view: DrawingView?, modifier: Modifier = Modifier, onSave: (Map<String, Bitmap>, Bitmap?) -> Unit) {
    Column(modifier.fillMaxWidth().heightIn(max=360.dp).clip(RoundedCornerShape(20.dp)).background(Surface).border(1.dp,StrokeC,RoundedCornerShape(20.dp)).padding(14.dp)) {
        when (state.activePanel) {
            EditorPanel.BRUSHES -> BrushPanel(state)
            EditorPanel.COLORS -> ColorPanel(state)
            EditorPanel.LAYERS -> LayersPanel(state, view)
            EditorPanel.PALETTES -> PalettesPanel(state)
            EditorPanel.ANIMATION -> AnimationPanel(state, view)
            EditorPanel.PROJECT -> ProjectPanel(state, view, onSave)
            else -> {}
        }
    }
}

@Composable private fun BrushPanel(state: EditorState) {
    Text("Pincéis e ferramentas", color=Text, fontSize=14.sp)
    Spacer(Modifier.height(8.dp))
    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        BrushCatalog.builtIn.forEach { preset ->
            val active = preset.id == state.brushPreset.id && state.tool == Tool.BRUSH
            Box(Modifier.clip(RoundedCornerShape(10.dp)).background(if(active) Accent else Surface2).clickable { state.selectBrush(preset) }.padding(horizontal=10.dp, vertical=8.dp)) { Text(preset.name, color=Text, fontSize=12.sp) }
        }
    }
    Spacer(Modifier.height(8.dp))
    if (state.tool == Tool.ERASER) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { EraserMode.values().forEach { m -> PanelButton(m.name.lowercase().replaceFirstChar{it.uppercase()}, state.eraserMode==m) { state.eraserMode = m } } }
        Slider(state.eraserSize, { state.eraserSize = it }, valueRange=4f..120f); Text("Tamanho ${state.eraserSize.toInt()}px", color=Muted, fontSize=11.sp)
        Slider(state.eraserOpacity, { state.eraserOpacity = it }, valueRange=0.05f..1f); Text("Opacidade ${(state.eraserOpacity*100).toInt()}%", color=Muted, fontSize=11.sp)
    } else if (state.tool == Tool.BUCKET) {
        Text("Tolerância ${state.bucketTolerance}", color=Muted, fontSize=12.sp); Slider(state.bucketTolerance.toFloat(), { state.bucketTolerance = it.toInt() }, valueRange=0f..120f)
        Text("Fechar falhas ${state.bucketGapClosing}px", color=Muted, fontSize=12.sp); Slider(state.bucketGapClosing.toFloat(), { state.bucketGapClosing = it.toInt() }, valueRange=0f..6f)
        Text("Expandir ${state.bucketExpand}px", color=Muted, fontSize=12.sp); Slider(state.bucketExpand.toFloat(), { state.bucketExpand = it.toInt() }, valueRange=-4f..12f)
    } else {
        Text("Tamanho ${state.brushSettings.size.toInt()}px", color=Muted, fontSize=12.sp); Slider(state.brushSettings.size, { state.brushSettings = state.brushSettings.copy(size=it) }, valueRange=1f..120f)
        Text("Opacidade ${(state.brushSettings.opacity*100).toInt()}%", color=Muted, fontSize=12.sp); Slider(state.brushSettings.opacity, { state.brushSettings = state.brushSettings.copy(opacity=it) }, valueRange=0.05f..1f)
        Text("Suavização ${(state.brushSettings.smoothing*100).toInt()}%", color=Muted, fontSize=12.sp); Slider(state.brushSettings.smoothing, { state.brushSettings = state.brushSettings.copy(smoothing=it) }, valueRange=0f..1f)
    }
}

@Composable private fun ColorPanel(state: EditorState) {
    Text("Seletor de cores", color=Text, fontSize=14.sp)
    Row(Modifier.padding(vertical=8.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        PanelButton("Básico", state.colorTab==ColorTab.BASIC) { state.colorTab = ColorTab.BASIC }
        PanelButton("Gradiente", state.colorTab==ColorTab.GRADIENT) { state.colorTab = ColorTab.GRADIENT }
        PanelButton("Padrão", state.colorTab==ColorTab.PATTERN) { state.colorTab = ColorTab.PATTERN }
    }
    when (state.colorTab) {
        ColorTab.BASIC -> BasicColorTab(state)
        ColorTab.GRADIENT -> GradientTab(state)
        ColorTab.PATTERN -> PatternTab(state)
    }
}

@Composable private fun BasicColorTab(state: EditorState) {
    val hsv = ColorMath.rgbToHsv(state.activeColor)
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf(BasicPickerMode.WHEEL to "Roda", BasicPickerMode.HSV to "HSV", BasicPickerMode.RGB to "RGB", BasicPickerMode.HEX to "HEX").forEach { (m,l) -> PanelButton(l, state.basicPickerMode==m) { state.basicPickerMode = m } }
    }
    Spacer(Modifier.height(8.dp))
    when (state.basicPickerMode) {
        BasicPickerMode.WHEEL -> WheelPicker(state, hsv)
        BasicPickerMode.HSV, BasicPickerMode.HSL -> HsvSliders(state, hsv)
        BasicPickerMode.RGB -> RgbSliders(state)
        BasicPickerMode.HEX -> HexInput(state)
    }
    Text("Alpha ${(state.activeAlpha*100).toInt()}%", color=Muted, fontSize=12.sp)
    Slider(state.activeAlpha, { state.activeAlpha = it; state.pickColor(ColorMath.withAlpha(state.activeColor, (it*255).toInt())) }, valueRange=0f..1f)
    Row(verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(38.dp).clip(RoundedCornerShape(8.dp)).background(Color(state.activeColor)).border(1.dp, StrokeC, RoundedCornerShape(8.dp)))
        Spacer(Modifier.width(8.dp)); Text(ColorMath.toHex(state.activeColor, true), color=Text, fontSize=12.sp)
        Spacer(Modifier.weight(1f)); PanelButton("Usar no balde/pincel", true) { state.tool = Tool.BRUSH }
    }
    Spacer(Modifier.height(8.dp))
    Text("Recentes", color=Muted, fontSize=12.sp)
    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        state.recentColors.forEach { c -> Box(Modifier.size(28.dp).clip(CircleShape).background(Color(c)).border(1.dp, StrokeC, CircleShape).clickable { state.pickColor(c) }) }
    }
}

@Composable private fun WheelPicker(state: EditorState, hsv: Hsv) {
    Box(Modifier.size(180.dp).pointerInput(hsv.h, hsv.s, hsv.v) {
        detectTapGestures { off ->
            val cx = size.width/2f; val cy = size.height/2f; val dx = off.x-cx; val dy = off.y-cy; val r = min(cx,cy)
            val dist = min(1f, sqrt(dx*dx+dy*dy)/r); val angle = (atan2(dy, dx) * 180f / PI.toFloat() + 360f) % 360f
            state.pickColor(ColorMath.hsvToRgb(Hsv(angle, dist, hsv.v), (state.activeAlpha*255).toInt()))
        }
    }) {
        Canvas(Modifier.fillMaxSize()) {
            val r = size.minDimension/2f
            drawCircle(brush = Brush.sweepGradient(listOf(Color.Red, Color.Yellow, Color.Green, Color.Cyan, Color.Blue, Color.Magenta, Color.Red)))
            drawCircle(Brush.radialGradient(listOf(Color.White, Color.Transparent)), radius=r)
            val ang = Math.toRadians(hsv.h.toDouble())
            val px = center.x + cos(ang).toFloat()*r*hsv.s; val py = center.y + sin(ang).toFloat()*r*hsv.s
            drawCircle(Color.White, radius=8f, center=Offset(px,py), style=Stroke(3f))
        }
    }
    Text("Valor ${(hsv.v*100).toInt()}%", color=Muted, fontSize=12.sp)
    Slider(hsv.v, { state.pickColor(ColorMath.hsvToRgb(hsv.copy(v=it), (state.activeAlpha*255).toInt())) }, valueRange=0f..1f)
}

@Composable private fun HsvSliders(state: EditorState, hsv: Hsv) {
    Text("Matiz ${hsv.h.toInt()}°", color=Muted, fontSize=12.sp); Slider(hsv.h, { state.pickColor(ColorMath.hsvToRgb(hsv.copy(h=it),(state.activeAlpha*255).toInt())) }, valueRange=0f..360f)
    Text("Saturação ${(hsv.s*100).toInt()}%", color=Muted, fontSize=12.sp); Slider(hsv.s, { state.pickColor(ColorMath.hsvToRgb(hsv.copy(s=it),(state.activeAlpha*255).toInt())) }, valueRange=0f..1f)
    Text("Valor ${(hsv.v*100).toInt()}%", color=Muted, fontSize=12.sp); Slider(hsv.v, { state.pickColor(ColorMath.hsvToRgb(hsv.copy(v=it),(state.activeAlpha*255).toInt())) }, valueRange=0f..1f)
}
@Composable private fun RgbSliders(state: EditorState) {
    val r = ColorMath.red(state.activeColor); val g = ColorMath.green(state.activeColor); val b = ColorMath.blue(state.activeColor)
    Text("R $r", color=Muted); Slider(r.toFloat(), { state.pickColor(ColorMath.argb((state.activeAlpha*255).toInt(), it.toInt(), g, b)) }, valueRange=0f..255f)
    Text("G $g", color=Muted); Slider(g.toFloat(), { state.pickColor(ColorMath.argb((state.activeAlpha*255).toInt(), r, it.toInt(), b)) }, valueRange=0f..255f)
    Text("B $b", color=Muted); Slider(b.toFloat(), { state.pickColor(ColorMath.argb((state.activeAlpha*255).toInt(), r, g, it.toInt())) }, valueRange=0f..255f)
}
@Composable private fun HexInput(state: EditorState) { var text by remember(state.activeColor) { mutableStateOf(ColorMath.toHex(state.activeColor, false)) }; OutlinedTextField(value=text, onValueChange={ text=it; ColorMath.fromHex(it)?.let { c -> state.pickColor(ColorMath.withAlpha(c,(state.activeAlpha*255).toInt())) } }, label={Text("HEX")}, singleLine=true) }

@Composable private fun GradientTab(state: EditorState) {
    Text("Gradiente (base configurável)", color=Text, fontSize=13.sp)
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { PanelButton("Linear", state.gradientType==GradientType.LINEAR) { state.gradientType = GradientType.LINEAR }; PanelButton("Radial", state.gradientType==GradientType.RADIAL) { state.gradientType = GradientType.RADIAL } }
    Text("Ângulo ${state.gradientAngle.toInt()}°", color=Muted, fontSize=12.sp); Slider(state.gradientAngle, { state.gradientAngle = it }, valueRange=0f..360f)
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.horizontalScroll(rememberScrollState())) {
        state.gradientStops.forEachIndexed { i, s -> Box(Modifier.size(34.dp).clip(CircleShape).background(Color(s.color)).border(if(i==state.selectedGradientStop)2.dp else 1.dp, if(i==state.selectedGradientStop) Color.White else StrokeC, CircleShape).clickable { state.selectedGradientStop = i }) }
        PanelButton("+ Stop", false) { state.gradientStops.add(GradientStop(newId("gs"), 0.5f, state.activeColor)); state.selectedGradientStop = state.gradientStops.lastIndex }
    }
    Spacer(Modifier.height(8.dp))
    PanelButton("Aplicar cor ativa no stop", true) { val i = state.selectedGradientStop.coerceIn(0, state.gradientStops.lastIndex.coerceAtLeast(0)); if (state.gradientStops.isNotEmpty()) state.gradientStops[i] = state.gradientStops[i].copy(color = state.activeColor) }
    Text("Aplicação de gradiente no balde/canvas será finalizada na próxima etapa de pintura avançada.", color=Muted, fontSize=11.sp)
}

@Composable private fun PatternTab(state: EditorState) {
    Text("Padrões", color=Text, fontSize=13.sp)
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { listOf("grid" to "Grade","dots" to "Pontos","lines" to "Linhas").forEach { (id,name) -> PanelButton(name, state.selectedPatternId==id) { state.selectedPatternId = id } } }
    Text("Biblioteca de padrões importáveis e aplicação no balde entram na etapa de pintura avançada.", color=Muted, fontSize=11.sp)
}

@Composable private fun LayersPanel(state: EditorState, view: DrawingView?) {
    val project = state.project
    Row(verticalAlignment = Alignment.CenterVertically) { Text("Camadas", color=Text, fontSize=14.sp); Spacer(Modifier.weight(1f)); PanelButton("+ Camada", false) { val layer = Layer(newId("l"), "Camada ${project.layers.size+1}"); project.layers.add(layer); project.frames.forEach { f -> f.layerIds.add(layer.id) }; state.activeLayerId = layer.id; state.markDirty(); view?.renderComposite() } }
    Spacer(Modifier.height(8.dp))
    Column(Modifier.verticalScroll(rememberScrollState())) {
        project.layers.asReversed().forEach { layer ->
            val active = layer.id == state.activeLayerId
            Column(Modifier.fillMaxWidth().padding(vertical=4.dp).clip(RoundedCornerShape(12.dp)).background(if(active) Surface2 else Color(0xFF202833)).border(1.dp, StrokeC, RoundedCornerShape(12.dp)).padding(10.dp).clickable { state.activeLayerId = layer.id }) {
                Row(verticalAlignment = Alignment.CenterVertically) { Text(layer.name, color=Text, fontSize=13.sp, modifier=Modifier.weight(1f)); PanelButton(if(layer.visible) "Vis" else "Oculto", layer.visible) { layer.visible = !layer.visible; state.markDirty(); view?.renderComposite() }; Spacer(Modifier.width(6.dp)); PanelButton(if(layer.locked) "Lock" else "Livre", layer.locked) { layer.locked = !layer.locked; state.markDirty() } }
                Text("Opacidade ${(layer.opacity*100).toInt()}%", color=Muted, fontSize=11.sp); Slider(layer.opacity, { layer.opacity = it; state.markDirty(); view?.renderComposite() }, valueRange=0f..1f)
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    PanelButton("Duplicar", false) {
                        val copy = layer.copy(id=newId("l"), name = layer.name+" cópia")
                        val idx = project.layers.indexOf(layer); project.layers.add((idx+1).coerceAtMost(project.layers.size), copy)
                        project.frames.forEach { f -> val src = view?.store?.get(f.id, layer.id); if (src != null) view.store.put(f.id, copy.id, src.copy(Bitmap.Config.ARGB_8888, true)); val li = f.layerIds.indexOf(layer.id); if (li>=0) f.layerIds.add(li+1, copy.id) else f.layerIds.add(copy.id) }
                        state.markDirty(); view?.renderComposite()
                    }
                    PanelButton("Excluir", false) {
                        if (project.layers.size > 1) {
                            project.layers.removeAll { it.id==layer.id }
                            project.frames.forEach { f -> f.layerIds.removeAll { id -> id == layer.id } }
                            view?.store?.removeLayer(layer.id)
                            state.activeLayerId = project.layers.last().id
                            state.markDirty(); view?.renderComposite()
                        }
                    }
                }
            }
        }
    }
}

@Composable private fun PalettesPanel(state: EditorState) {
    Text("Paletas", color=Text, fontSize=14.sp)
    Spacer(Modifier.height(8.dp))
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        PanelButton("Nova global", false) { val p = Palette(newId("pal"), "Paleta ${state.globalPalettes.size+1}", scope = PaletteScope.GLOBAL); p.colors.add(PaletteColor(newId("pc"), state.activeColor)); state.globalPalettes.add(p); state.activePaletteId = p.id; state.markDirty() }
        PanelButton("Nova projeto", false) { val p = Palette(newId("pal"), "Projeto ${state.projectPalettes.size+1}", scope = PaletteScope.PROJECT, projectId = state.project.id); p.colors.add(PaletteColor(newId("pc"), state.activeColor)); state.projectPalettes.add(p); state.activePaletteId = p.id; state.markDirty() }
        PanelButton("Salvar cor", false) { val pal = (state.globalPalettes + state.projectPalettes).firstOrNull { it.id == state.activePaletteId } ?: return@PanelButton; pal.colors.add(PaletteColor(newId("pc"), state.activeColor)); state.markDirty() }
    }
    Spacer(Modifier.height(8.dp))
    Column(Modifier.verticalScroll(rememberScrollState())) {
        (state.projectPalettes + state.globalPalettes).forEach { pal ->
            Column(Modifier.fillMaxWidth().padding(vertical=4.dp).clip(RoundedCornerShape(12.dp)).background(Surface2).border(1.dp, StrokeC, RoundedCornerShape(12.dp)).padding(10.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) { Text(pal.name + if (pal.scope==PaletteScope.PROJECT) " • projeto" else " • global", color=Text, modifier=Modifier.weight(1f), fontSize=12.sp); PanelButton("Usar", pal.id==state.activePaletteId) { state.activePaletteId = pal.id } }
                Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) { pal.colors.forEach { c -> Box(Modifier.size(28.dp).clip(CircleShape).background(Color(c.color)).border(1.dp, StrokeC, CircleShape).clickable { state.pickColor(c.color) }) } }
            }
        }
        Spacer(Modifier.height(8.dp))
        Text("Harmonia rápida", color=Muted, fontSize=12.sp)
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            PanelButton("Comp.", false) { addGeneratedPalette(state, "Complementar", PaletteHarmony.generate(state.activeColor, com.atelie.studio.engine.color.HarmonyType.COMPLEMENTARY)) }
            PanelButton("Anál.", false) { addGeneratedPalette(state, "Análoga", PaletteHarmony.generate(state.activeColor, com.atelie.studio.engine.color.HarmonyType.ANALOGOUS)) }
            PanelButton("Tríade", false) { addGeneratedPalette(state, "Tríade", PaletteHarmony.generate(state.activeColor, com.atelie.studio.engine.color.HarmonyType.TRIADIC)) }
        }
    }
}
private fun addGeneratedPalette(state: EditorState, name: String, colors: List<Long>) { val p = Palette(newId("pal"), "$name ${state.globalPalettes.size+1}", scope = PaletteScope.GLOBAL); colors.forEach { p.colors.add(PaletteColor(newId("pc"), it)) }; state.globalPalettes.add(p); state.activePaletteId = p.id; state.markDirty() }

@Composable private fun AnimationPanel(state: EditorState, view: DrawingView?) {
    val project = state.project
    Text("Animação / Timeline", color=Text, fontSize=14.sp)
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier=Modifier.padding(vertical=8.dp)) {
        PanelButton(if (state.isPlaying) "Pausar" else "Reproduzir", state.isPlaying) { state.isPlaying = !state.isPlaying }
        PanelButton("+ Frame", false) { addFrame(state, view, duplicate = false) }
        PanelButton("Duplicar", false) { addFrame(state, view, duplicate = true) }
        PanelButton("Excluir", false) { deleteFrame(state, view) }
    }
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { PanelButton("Onion ${if(state.onionEnabled) "ON" else "OFF"}", state.onionEnabled) { state.onionEnabled = !state.onionEnabled }; Text("FPS ${project.fps}", color=Muted, fontSize=12.sp) }
    Slider(project.fps.toFloat(), { project.fps = it.toInt().coerceIn(1,60); state.exportFps = project.fps; state.markDirty() }, valueRange=1f..24f)
    LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) { items(project.frames) { frame -> val idx = frame.index; val active = idx == state.currentFrameIndex; Box(Modifier.size(56.dp,72.dp).clip(RoundedCornerShape(10.dp)).background(if(active) Accent else Surface2).border(1.dp, StrokeC, RoundedCornerShape(10.dp)).clickable { state.currentFrameIndex = idx; view?.renderComposite() }, contentAlignment = Alignment.Center) { Text("${idx+1}", color=Text) } } }
    Text("Casca de cebola: antes ${state.onionBefore} / depois ${state.onionAfter}", color=Muted, fontSize=11.sp)
}

private fun addFrame(state: EditorState, view: DrawingView?, duplicate: Boolean) {
    val p = state.project; val cur = state.currentFrameIndex.coerceIn(0, p.frames.lastIndex); val curFrame = p.frames[cur]
    val newFrame = Frame(id=newId("f"), index=cur+1, layerIds = p.layers.map{it.id}.toMutableList())
    p.frames.add(cur+1, newFrame); p.frames.forEachIndexed { i, f -> f.index = i }
    p.layers.forEach { l -> view?.store?.get(newFrame.id, l.id) }
    if (duplicate) { p.layers.forEach { l -> val src = view?.store?.get(curFrame.id, l.id) ?: return@forEach; view.store.put(newFrame.id, l.id, src.copy(Bitmap.Config.ARGB_8888, true)) } }
    state.currentFrameIndex = cur+1; state.markDirty(); view?.renderComposite()
}
private fun deleteFrame(state: EditorState, view: DrawingView?) {
    val p = state.project; if (p.frames.size <= 1) return
    val idx = state.currentFrameIndex; val f = p.frames.removeAt(idx); view?.store?.removeFrame(f.id)
    p.frames.forEachIndexed { i, fr -> fr.index = i }; state.currentFrameIndex = idx.coerceAtMost(p.frames.lastIndex); state.markDirty(); view?.renderComposite()
}

@Composable private fun ProjectPanel(state: EditorState, view: DrawingView?, onSave: (Map<String, Bitmap>, Bitmap?) -> Unit) {
    val ctx = LocalContext.current
    Text("Projeto e exportação", color=Text, fontSize=14.sp)
    Spacer(Modifier.height(8.dp))
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        PanelButton("Salvar projeto", false) { val thumb = view?.exportComposite(state.currentFrameIndex); onSave(view?.exportAllPixels() ?: emptyMap(), thumb); thumb?.recycle(); state.statusMessage = "Projeto salvo" }
        PanelButton("Limpar camada", false) { state.clearTick++ }
    }
    Spacer(Modifier.height(8.dp))
    Text("FPS: ${state.exportFps}", color=Muted, fontSize=12.sp)
    Slider(state.exportFps.toFloat(), { state.exportFps = it.toInt().coerceIn(1,60); state.project.fps = state.exportFps; state.markDirty() }, valueRange=1f..60f)
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        PanelButton("Exportar GIF", false) { export(state, view, ctx, "gif") }
        PanelButton("Exportar PNG", false) { export(state, view, ctx, "png") }
    }
    if (state.exportBusy) { Spacer(Modifier.height(8.dp)); LinearProgressIndicator(modifier=Modifier.fillMaxWidth()) }
    state.exportMessage?.let { Spacer(Modifier.height(8.dp)); Text(it, color=Muted, fontSize=12.sp) }
}

private fun export(state: EditorState, view: DrawingView?, ctx: android.content.Context, fmt: String) {
    if (view == null || state.exportBusy) return
    state.exportBusy = true; state.exportMessage = "Exportando..."
    Thread {
        try {
            val dir = File(ctx.getExternalFilesDir(null), "exports").apply { mkdirs() }
            if (fmt == "png") {
                val bmp = view.exportComposite(state.currentFrameIndex) ?: throw IllegalStateException("Sem frame")
                val f = File(dir, "${state.project.name}_${System.currentTimeMillis()}.png")
                f.outputStream().use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }; bmp.recycle()
                state.exportMessage = "PNG salvo: ${f.absolutePath}"
            } else {
                val frames = state.project.frames.indices.mapNotNull { view.exportComposite(it) }
                val f = File(dir, "${state.project.name}_${System.currentTimeMillis()}.gif")
                val delays = List(frames.size.coerceAtLeast(1)) { (1000f / state.exportFps.coerceAtLeast(1)).toInt() }
                f.outputStream().use { com.atelie.studio.engine.export.GifEncoder.encode(frames, delays, it, loop = state.exportLoop) }
                frames.forEach { it.recycle() }
                state.exportMessage = "GIF salvo: ${f.absolutePath}"
            }
        } catch (e: Exception) { state.exportMessage = "Erro na exportação: ${e.message}" }
        finally { state.exportBusy = false }
    }.start()
}
