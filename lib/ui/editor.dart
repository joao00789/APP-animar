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
import 'studio_slider.dart';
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
    await ProjectStore.save(doc);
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
          child: LayoutBuilder(builder: (context, constraints) {
            final landscape =
                MediaQuery.orientationOf(context) == Orientation.landscape;
            if (landscape) {
              return Column(children: [
                SizedBox(
                  height: 46,
                  child: ListenableBuilder(listenable: doc, builder: (_, __) => _bar()),
                ),
                Expanded(
                  child: Row(children: [
                    if (!_focus) _landscapeTools(context),
                    Expanded(child: CanvasView(doc: doc, tools: tools, fit: fit)),
                    if (!_focus)
                      SizedBox(width: 212, child: _landscapeInspector(context)),
                  ]),
                ),
                if (!_focus)
                  SizedBox(
                    height: constraints.maxHeight.clamp(118.0, 136.0).toDouble(),
                    child: Timeline(doc: doc),
                  ),
              ]);
            }
            return Column(children: [
              ListenableBuilder(listenable: doc, builder: (_, __) => _bar()),
              Expanded(child: CanvasView(doc: doc, tools: tools, fit: fit)),
              if (!_focus) Timeline(doc: doc),
              if (!_focus)
                ListenableBuilder(listenable: tools, builder: (_, __) => _dock()),
            ]);
          }),
        ),
      );

  Widget _landscapeTools(BuildContext context) => Container(
        width: 52,
        color: P.bg,
        child: ListenableBuilder(
          listenable: tools,
          builder: (_, __) => Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _btn(Icons.brush_outlined, () => showBrushPanel(context, tools),
                  tip: 'Pincéis'),
              _btn(
                  tools.brush.erase
                      ? toolIconForBrush(tools.brush)
                      : Icons.auto_fix_normal,
                  _toggleEraser,
                  on: tools.brush.erase, tip: 'Borracha'),
              _btn(
                Icons.format_color_fill,
                () => tools.set(() => tools.mode =
                    tools.mode == Mode.fill ? Mode.draw : Mode.fill),
                on: tools.mode == Mode.fill,
                tip: 'Balde',
              ),
              _btn(
                Icons.colorize,
                () => tools.set(() => tools.mode =
                    tools.mode == Mode.pick ? Mode.draw : Mode.pick),
                on: tools.mode == Mode.pick,
                tip: 'Conta-gotas',
              ),
              _btn(Icons.palette_outlined,
                  () => showPalettePanel(context, tools, pal),
                  tip: 'Cores e paletas'),
              _btn(Icons.layers_outlined, () => showLayersPanel(context, doc),
                  tip: 'Camadas'),
              GestureDetector(
                onTap: _color,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tools.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: P.text, width: 2),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _landscapeInspector(BuildContext context) =>
      ListenableBuilder(
        listenable: Listenable.merge([doc, tools]),
        builder: (_, __) => Container(
          color: P.graphite,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    tools.mode == Mode.fill ? 'PREENCHIMENTO' : 'PINCEL',
                    style: TextStyle(
                      color: P.slate,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .5,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Camadas',
                  onPressed: () => showLayersPanel(context, doc),
                  icon: const Icon(Icons.layers_outlined, size: 20),
                ),
              ]),
              if (tools.mode != Mode.fill)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: P.text,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => showBrushPanel(context, tools),
                  icon: const Icon(Icons.brush, size: 18),
                  label: Text(tools.brush.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              if (tools.mode == Mode.fill) ..._fillSliders()
              else ...[
                _slider('Tamanho', tools.brush.size, 1, 150,
                    (v) => tools.brush.size = v),
                _slider('Opacidade', tools.brush.opacity, .05, 1,
                    (v) => tools.brush.opacity = v),
                _slider('Suavização', tools.brush.smooth, 0, .95,
                    (v) => tools.brush.smooth = v),
              ],
              const Divider(height: 16),
              Row(children: [
                Expanded(
                  child: Text(
                    doc.layers.isEmpty ? 'Sem camada' : doc.layer.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Nova camada',
                  onPressed: doc.addLayer,
                  icon: const Icon(Icons.add, size: 20),
                ),
              ]),
              Text(
                '${doc.layers.length} camadas · quadro ${doc.cur + 1}',
                style: TextStyle(color: P.slate, fontSize: 11),
              ),
              const SizedBox(height: 8),
              for (var i = doc.layers.length - 1;
                  i >= 0 && i >= doc.layers.length - 4;
                  i--)
                _layerPreview(i),
              OutlinedButton.icon(
                onPressed: () => showLayersPanel(context, doc),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Organizar camadas'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: P.text,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
              const SizedBox(height: 6),
              Row(children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: tools.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: P.text),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '#${tools.color.value.toRadixString(16).substring(2).toUpperCase()}',
                    style: TextStyle(color: P.slate, fontSize: 12),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Selecionar cor',
                  onPressed: _color,
                  icon: const Icon(Icons.color_lens_outlined, size: 20),
                ),
              ]),
            ],
          ),
        ),
      );

  Widget _layerPreview(int index) {
    final layer = doc.layers[index];
    final selected = index == doc.active;
    return InkWell(
      onTap: () {
        doc.active = index;
        doc.changed();
      },
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: selected ? P.violet.withOpacity(.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 30, height: 30),
            padding: EdgeInsets.zero,
            tooltip: layer.visible ? 'Ocultar camada' : 'Mostrar camada',
            onPressed: () {
              layer.visible = !layer.visible;
              doc.changed();
            },
            icon: Icon(
              layer.visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              size: 17,
            ),
          ),
          Container(
            width: 25,
            height: 25,
            color: Colors.white,
            child: layer.img == null
                ? null
                : RawImage(image: layer.img, fit: BoxFit.contain),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              layer.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: selected ? P.text : P.slate,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _bar() => LayoutBuilder(builder: (context, bounds) {
        final compact = bounds.maxWidth < 420;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(children: [
            Builder(builder:(ctx)=>_btn(Icons.menu, () => Scaffold.of(ctx).openDrawer(), tip:'Menu')),
            _btn(Icons.arrow_back, () async { await _save(); if (mounted) Navigator.pop(context); }, tip: 'Voltar'),
            Expanded(child: Text(doc.name, overflow: TextOverflow.ellipsis, style: TextStyle(color: P.slate))),
            _btn(Icons.undo, doc.canUndo ? doc.undo : null, tip: 'Desfazer'),
            _btn(Icons.redo, doc.canRedo ? doc.redo : null, tip: 'Refazer'),
            if (!compact) ...[
              _btn(Icons.fit_screen, () => fit.value++, tip: 'Ajustar à tela'),
              _btn(Icons.layers_outlined, () => showLayersPanel(context, doc), tip: 'Camadas'),
            ],
            _btn(Icons.ios_share, () => showExportPanel(context, doc), tip: 'Exportar'),
          ]),
        );
      });

  Drawer _drawer(BuildContext context) => Drawer(backgroundColor: P.graphite, child: SafeArea(child: ListView(padding: EdgeInsets.zero, children:[
    DrawerHeader(decoration: BoxDecoration(color: P.bg), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text('Studio Anim', style: TextStyle(fontSize:22,fontWeight:FontWeight.w700,color:P.text)), const SizedBox(height:8), Text(doc.name, style: TextStyle(color:P.slate))])),
    _di(Icons.brush, 'Pincéis', ()=>showBrushPanel(context, tools)),
    _di(Icons.palette_outlined, 'Cores e paletas', ()=>showPalettePanel(context, tools, pal)),
    _di(Icons.layers_outlined, 'Camadas', ()=>showLayersPanel(context, doc)),
    _di(Icons.fit_screen, 'Ajustar tela ao desenho', ()=>fit.value++),
    _di(Icons.grid_on, 'Guias, formas e malha', ()=>showGuidesPanel(context, tools, doc, _focus, (v)=>setState(()=>_focus=v))),
    _di(Icons.straighten, 'Réguas', ()=>tools.set(()=>tools.rulers=!tools.rulers)),
    _di(Icons.texture, 'Folha de desenho', ()=>showCanvasSettings(context, doc)),
    _di(Icons.color_lens_outlined, 'Temas do app', ()=>showThemePanel(context)),
    _di(Icons.ios_share, 'Exportar', ()=>showExportPanel(context, doc)),
    const Divider(),
    SwitchListTile(title: Text('Modo foco'), value: _focus, onChanged:(v){ setState(()=>_focus=v); }),
  ])));
  Widget _di(IconData i, String t, VoidCallback f) => ListTile(leading: Icon(i, color:P.text), title: Text(t, style: TextStyle(color:P.text)), onTap:(){ Navigator.pop(context); f(); });

  Widget _slider(String label, double v, double min, double max,
          void Function(double) f) =>
      StudioSlider(
        label: label,
        value: v,
        min: min,
        max: max,
        compact: true,
        icon: label.startsWith('Tamanho') ? Icons.brush_outlined : null,
        onChanged: (x) => tools.set(() => f(x)),
      );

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
          _btn(
            b.erase ? toolIconForBrush(b) : Icons.auto_fix_normal,
            _toggleEraser,
            on: b.erase,
            tip: 'Borracha',
          ),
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
          _btn(Icons.change_history, ()=>tools.set(()=>tools.shape = tools.shape==ShapeKind.triangle?ShapeKind.none:ShapeKind.triangle), on: tools.shape==ShapeKind.triangle, tip:'Triângulo'),
          _btn(Icons.straighten, ()=>tools.set(()=>tools.rulers=!tools.rulers), on: tools.rulers, tip:'Réguas'),
        ])),
        if (showSliders || tools.mode == Mode.fill) ...[
          if (tools.mode == Mode.fill) ..._fillSliders() else ...[
            _slider('Tamanho', b.size, 1, 150, (v) => b.size = v),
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
