package com.atelie.studio.feature.editor.state

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.atelie.studio.core.model.*
import com.atelie.studio.engine.brush.BrushCatalog

enum class EditorPanel { NONE, BRUSHES, COLORS, LAYERS, PALETTES, PROJECT, ANIMATION, EXPORT }
enum class ColorTab { BASIC, GRADIENT, PATTERN }
enum class BasicPickerMode { WHEEL, HSV, HSL, RGB, HEX }

class EditorState(
    initialProject: Project = Project.newDrawing("Novo desenho", 720, 1280)
) {
    var project by mutableStateOf(initialProject)
    var tool by mutableStateOf(Tool.BRUSH)
    var activePanel by mutableStateOf(EditorPanel.NONE)
    var colorTab by mutableStateOf(ColorTab.BASIC)
    var basicPickerMode by mutableStateOf(BasicPickerMode.WHEEL)

    var brushPreset: BrushPreset by mutableStateOf(BrushCatalog.builtIn.first())
    var brushSettings: BrushSettings by mutableStateOf(brushPreset.settings)
    var eraserMode by mutableStateOf(EraserMode.STANDARD)
    var eraserSize by mutableFloatStateOf(24f)
    var eraserOpacity by mutableFloatStateOf(1f)
    var eraserHardness by mutableFloatStateOf(0.9f)

    var activeColor by mutableLongStateOf(0xFF1B1E23)
    var secondaryColor by mutableLongStateOf(0xFFFFFFFF)
    var activeAlpha by mutableFloatStateOf(1f)
    var recentColors = mutableStateListOf<Long>(
        0xFF1B1E23, 0xFFFFFFFF, 0xFF34465C, 0xFF38594E, 0xFF704C5A, 0xFF55466F
    )

    // Gradient
    var gradientType by mutableStateOf(GradientType.LINEAR)
    var gradientAngle by mutableFloatStateOf(0f)
    val gradientStops = mutableStateListOf(
        GradientStop(newId("gs"), 0f, 0xFF34465C),
        GradientStop(newId("gs"), 1f, 0xFF38594E),
    )
    var selectedGradientStop by mutableIntStateOf(0)

    // Pattern
    var selectedPatternId by mutableStateOf<String?>(null)

    // Palettes
    val globalPalettes = mutableStateListOf<Palette>()
    val projectPalettes = mutableStateListOf<Palette>()
    var activePaletteId by mutableStateOf<String?>(null)

    // Layers / frames
    var activeLayerId by mutableStateOf(project.layers.firstOrNull()?.id)
    var currentFrameIndex by mutableIntStateOf(0)
    var isPlaying by mutableStateOf(false)
    var onionEnabled by mutableStateOf(false)
    var onionBefore by mutableIntStateOf(2)
    var onionAfter by mutableIntStateOf(1)
    var onionOpacity by mutableFloatStateOf(0.35f)

    // Bucket
    var bucketTolerance by mutableIntStateOf(24)
    var bucketGapClosing by mutableIntStateOf(1)
    var bucketExpand by mutableIntStateOf(0)

    // View/canvas commands
    var canUndo by mutableStateOf(false)
    var canRedo by mutableStateOf(false)
    var undoTick by mutableIntStateOf(0)
    var redoTick by mutableIntStateOf(0)
    var clearTick by mutableIntStateOf(0)
    var undoTickConsumed by mutableIntStateOf(0)
    var redoTickConsumed by mutableIntStateOf(0)
    var clearTickConsumed by mutableIntStateOf(0)

    // Export
    var exportFormat by mutableStateOf("GIF")
    var exportFps by mutableIntStateOf(project.fps)
    var exportLoop by mutableStateOf(true)
    var exportTransparent by mutableStateOf(true)
    var exportBusy by mutableStateOf(false)
    var exportMessage by mutableStateOf<String?>(null)

    fun selectBrush(preset: BrushPreset) {
        brushPreset = preset
        brushSettings = preset.settings
        tool = Tool.BRUSH
    }

    fun pickColor(color: Long) {
        activeColor = color
        recentColors.remove(color)
        recentColors.add(0, color)
        if (recentColors.size > 24) recentColors.removeAt(recentColors.lastIndex)
    }

    fun activeLayer(): Layer? = project.layers.firstOrNull { it.id == activeLayerId }
        ?: project.layers.lastOrNull()?.also { activeLayerId = it.id }

    fun ensureBaseFrame() {
        if (project.frames.isEmpty()) {
            val layerIds = project.layers.map { it.id }
            project.frames.add(Frame(id = newId("f"), index = 0, layerIds = layerIds.toMutableList()))
        }
        if (project.layers.isEmpty()) {
            val l = Layer(id = newId("l"), name = "Camada 1")
            project.layers.add(l)
            project.frames.forEach { it.layerIds.toMutableList().let { ids -> } }
            activeLayerId = l.id
        }
    }
}
