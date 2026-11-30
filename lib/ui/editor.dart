import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../core/brush/brush_def.dart';
import '../core/brush/tool_state.dart';
import '../core/engine/document.dart';
import '../core/palette/palette_state.dart';
import '../core/project/project_store.dart';
import 'brush_panel.dart';
import 'export_panel.dart';
import 'guides_panel.dart';
import 'timeline.dart';
import 'palette_panel.dart';
import 'canvas_view.dart';
import 'layers_panel.dart';
import 'theme.dart';

class EditorScreen extends StatefulWidget {
  final Document doc;
  const EditorScreen({super.key, required this.doc});
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> with WidgetsBindingObserver {
  Document get doc => widget.doc;
  Timer? _as;
  bool _focus = false;
  final tools = ToolState();
  final pal = PaletteState();
  final fit = ValueNotifier<int>(0);
  bool showSliders = false;
  BrushDef? _prev;

  @override
  void initState() {
    super.initState();
    tools.loadCustom();
    pal.load().then((_) { pal.loadProjectPalettes(doc.projectPalettes); if (mounted) setState((){}); });
    doc.onDirty = () {
      _as?.cancel();
      _as = Timer(const Duration(seconds: 3), _save);
    };
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> _save() async {
    doc.projectPalettes = pal.projectPalettesJson();
    await _save();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed) _save();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _as?.cancel();
    _save();
    doc.onDirty = null;
    super.dispose();
  }

  Widget _btn(IconData i, VoidCallback? f, {bool on = false, String? tip}) =>
      IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: tip,
          onPressed: f,
          icon: Icon(i),
          style: IconButton.styleFrom(
              backgroundColor: on ? P.violet : Colors.transparent,
              foregroundColor: P.text,
              disabledForegroundColor: P.slate));

  void _toggleEraser() {
    tools.mode = Mode.draw;
    if (tools.brush.erase) {
      tools.select(_prev ?? builtinBrushes.first);
    } else {
      _prev = tools.brush.copy();
      tools.select(builtinBrushes.firstWhere((b) => b.id == 'eraser'));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            ListenableBuilder(listenable: doc, builder: (_, __) => _bar()),
            Expanded(child: CanvasView(doc: doc, tools: tools, fit: fit)),
            if (!_focus) Timeline(doc: doc),
            if (!_focus) ListenableBuilder(listenable: tools, builder: (_, __) => _dock()),
          ]),
        ),
      );

  Widget _bar() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(children: [
          _btn(Icons.arrow_back, () async {
            await ProjectStore.save(doc);
            if (mounted) Navigator.pop(context);
          }),
          Expanded(
              child: Text(doc.name,
                  style: const TextStyle(color: P.slate))),
          _btn(Icons.undo, doc.canUndo ? doc.undo : null, tip: 'Desfazer'),
          _btn(Icons.redo, doc.canRedo ? doc.redo : null, tip: 'Refazer'),
          _btn(Icons.fit_screen, () => fit.value++, tip: 'Ajustar à tela'),
          _btn(Icons.layers_outlined, () => showLayersPanel(context, doc),
              tip: 'Camadas'),
          _btn(Icons.grid_on, () => showGuidesPanel(context, tools, _focus, (v) => setState(() => _focus = v)), tip: 'Guias e simetria'),
          _btn(Icons.ios_share, () => showExportPanel(context, doc), tip: 'Exportar'),
        ]),
      );

  Widget _slider(String label, double v, double min, double max,
          void Function(double) f) =>
      Row(children: [
        SizedBox(width: 96, child: Text(label, style: const TextStyle(fontSize: 13))),
        Expanded(
            child: Slider(
                value: v.clamp(min, max),
                min: min,
                max: max,
                onChanged: (x) => tools.set(() => f(x)))),
      ]);

  Widget _dock() {
    final b = tools.brush;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      decoration: const BoxDecoration(
          color: P.graphite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: P.text,
                  side: const BorderSide(color: P.slate),
                  alignment: Alignment.centerLeft),
              onPressed: () => showBrushPanel(context, tools),
              icon: const Icon(Icons.brush),
              label: Text(b.name, overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: 6),
          _btn(Icons.auto_fix_normal, _toggleEraser, on: b.erase, tip: 'Borracha'),
          _btn(Icons.tune, () => setState(() => showSliders = !showSliders),
              on: showSliders, tip: 'Ajustes'),
          GestureDetector(
            onTap: _color,
            child: Container(
              width: 36,
              height: 36,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(
                  color: tools.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: P.text, width: 2)),
            ),
          ),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _btn(Icons.format_color_fill,
              () => tools.set(() => tools.mode = tools.mode == Mode.fill ? Mode.draw : Mode.fill),
              on: tools.mode == Mode.fill, tip: 'Balde'),
          _btn(Icons.colorize,
              () => tools.set(() => tools.mode = tools.mode == Mode.pick ? Mode.draw : Mode.pick),
              on: tools.mode == Mode.pick, tip: 'Conta-gotas'),
          _btn(Icons.palette_outlined, () => showPalettePanel(context, tools, pal), tip: 'Paletas'),
        ]),
        if (showSliders || tools.mode == Mode.fill) ...[
          if (tools.mode == Mode.fill) ..._fillSliders() else ...[
            _slider('Tamanho ${b.size.round()}', b.size, 1, 150, (v) => b.size = v),
            _slider('Opacidade', b.opacity, .05, 1, (v) => b.opacity = v),
          ],
        ],
      ]),
    );
  }

  List<Widget> _fillSliders() {
    final f = tools.fill;
    return [
      _slider('Tolerância', f.tol, 0, .6, (v) => f.tol = v),
      _slider('Falhas ${f.gap}px', f.gap.toDouble(), 0, 10, (v) => f.gap = v.round()),
      _slider('Expandir ${f.grow}', f.grow.toDouble(), -4, 8, (v) => f.grow = v.round()),
      Wrap(spacing:8, children: [
        FilterChip(label: const Text('Todas as camadas'), selected: f.all, onSelected: (v) => tools.set(() => f.all = v)),
        FilterChip(label: const Text('Gradiente'), selected: f.gradient, onSelected: (v) => tools.set(() { f.gradient = v; if(v) f.pattern='none'; })),
        FilterChip(label: const Text('Padrão'), selected: f.pattern!='none', onSelected: (v) => tools.set(() { f.pattern = v ? 'dots' : 'none'; if(v) f.gradient=false; })),
      ]),
    ];
  }

  void _color() => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ColorPicker(
              pickerColor: tools.color,
              onColorChanged: (v) => tools.set(() => tools.color = v),
              enableAlpha: true,
              hexInputBar: true,
              displayThumbColor: true,
              labelTypes: const [
                ColorLabelType.rgb,
                ColorLabelType.hsv,
                ColorLabelType.hsl
              ],
            ),
          ));
}
