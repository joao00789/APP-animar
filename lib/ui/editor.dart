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
import 'theme_panel.dart';
import 'canvas_settings_panel.dart';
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
        drawer: _drawer(context),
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
          Builder(builder:(ctx)=>_btn(Icons.menu, () => Scaffold.of(ctx).openDrawer(), tip:'Menu')),
          _btn(Icons.arrow_back, () async { await _save(); if (mounted) Navigator.pop(context); }),
          Expanded(child: Text(doc.name, overflow: TextOverflow.ellipsis, style: TextStyle(color: P.slate))),
          _btn(Icons.undo, doc.canUndo ? doc.undo : null, tip: 'Desfazer'),
          _btn(Icons.redo, doc.canRedo ? doc.redo : null, tip: 'Refazer'),
          _btn(Icons.fit_screen, () => fit.value++, tip: 'Ajustar à tela'),
          _btn(Icons.layers_outlined, () => showLayersPanel(context, doc), tip: 'Camadas'),
          _btn(Icons.ios_share, () => showExportPanel(context, doc), tip: 'Exportar'),
        ]),
      );

  Drawer _drawer(BuildContext context) => Drawer(backgroundColor: P.graphite, child: SafeArea(child: ListView(padding: EdgeInsets.zero, children:[
    DrawerHeader(decoration: BoxDecoration(color: P.bg), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text('Studio Anim', style: TextStyle(fontSize:22,fontWeight:FontWeight.w700,color:P.text)), const SizedBox(height:8), Text(doc.name, style: TextStyle(color:P.slate))])),
    _di(Icons.brush, 'Pincéis', ()=>showBrushPanel(context, tools)),
    _di(Icons.palette_outlined, 'Cores e paletas', ()=>showPalettePanel(context, tools, pal)),
    _di(Icons.layers_outlined, 'Camadas', ()=>showLayersPanel(context, doc)),
    _di(Icons.grid_on, 'Guias, formas e malha', ()=>showGuidesPanel(context, tools, doc, _focus, (v)=>setState(()=>_focus=v))),
    _di(Icons.straighten, 'Réguas', ()=>tools.set(()=>tools.rulers=!tools.rulers)),
    _di(Icons.texture, 'Folha de desenho', ()=>showCanvasSettings(context, doc)),
    _di(Icons.color_lens_outlined, 'Temas do app', ()=>showThemePanel(context)),
    _di(Icons.ios_share, 'Exportar', ()=>showExportPanel(context, doc)),
    const Divider(),
    SwitchListTile(title: const Text('Modo foco'), value: _focus, onChanged:(v){ setState(()=>_focus=v); }),
  ])));
  Widget _di(IconData i, String t, VoidCallback f) => ListTile(leading: Icon(i, color:P.text), title: Text(t, style: TextStyle(color:P.text)), onTap:(){ Navigator.pop(context); f(); });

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
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      decoration: BoxDecoration(color: P.graphite.withOpacity(.98), borderRadius: const BorderRadius.vertical(top: Radius.circular(22))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: P.text, side: BorderSide(color: P.slate), alignment: Alignment.centerLeft),
              onPressed: () => showBrushPanel(context, tools),
              icon: const Icon(Icons.brush),
              label: Text(b.name, overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: 6),
          _btn(Icons.auto_fix_normal, _toggleEraser, on: b.erase, tip: 'Borracha'),
          _btn(Icons.tune, () => setState(() => showSliders = !showSliders), on: showSliders, tip: 'Ajustes'),
          GestureDetector(onTap: _color, child: AnimatedContainer(duration: const Duration(milliseconds:180), width: 36, height: 36, margin: const EdgeInsets.only(left: 4), decoration: BoxDecoration(color: tools.color, shape: BoxShape.circle, border: Border.all(color: P.text, width: 2)))),
        ]),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _btn(Icons.format_color_fill, () => tools.set(() => tools.mode = tools.mode == Mode.fill ? Mode.draw : Mode.fill), on: tools.mode == Mode.fill, tip: 'Balde'),
          _btn(Icons.colorize, () => tools.set(() => tools.mode = tools.mode == Mode.pick ? Mode.draw : Mode.pick), on: tools.mode == Mode.pick, tip: 'Conta-gotas'),
          _btn(Icons.palette_outlined, () => showPalettePanel(context, tools, pal), tip: 'Paletas'),
          _btn(Icons.horizontal_rule, ()=>tools.set(()=>tools.shape = tools.shape==ShapeKind.line?ShapeKind.none:ShapeKind.line), on: tools.shape==ShapeKind.line, tip:'Linha reta'),
          _btn(Icons.crop_square, ()=>tools.set(()=>tools.shape = tools.shape==ShapeKind.rect?ShapeKind.none:ShapeKind.rect), on: tools.shape==ShapeKind.rect, tip:'Retângulo'),
          _btn(Icons.circle_outlined, ()=>tools.set(()=>tools.shape = tools.shape==ShapeKind.ellipse?ShapeKind.none:ShapeKind.ellipse), on: tools.shape==ShapeKind.ellipse, tip:'Círculo/Elipse'),
          _btn(Icons.straighten, ()=>tools.set(()=>tools.rulers=!tools.rulers), on: tools.rulers, tip:'Réguas'),
        ])),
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
