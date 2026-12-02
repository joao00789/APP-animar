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
import 'eraser_icon.dart';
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
    try {
      await ProjectStore.save(doc);
    } catch (error, stackTrace) {
      debugPrint('Falha ao salvar o projeto: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Não foi possível salvar. Verifique o espaço livre.')),
        );
      }
    }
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

  Widget _btn(IconData i, VoidCallback? f,
          {bool on = false, String? tip, Widget? customIcon, bool compact = false}) =>
      IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: tip,
          onPressed: f,
          icon: customIcon ?? Icon(i, size: 20),
          style: IconButton.styleFrom(
              backgroundColor:
                  on ? P.violet.withOpacity(.2) : Colors.transparent,
              foregroundColor: on ? P.violet : P.text,
              disabledForegroundColor: P.slate,
              padding: EdgeInsets.zero,
              minimumSize: compact ? const Size(36, 36) : const Size(40, 40),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))));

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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 560;
              return Column(children: [
                ListenableBuilder(
                  listenable: doc,
                  builder: (_, __) => _bar(compact: compact),
                ),
                Expanded(child: CanvasView(doc: doc, tools: tools, fit: fit)),
                if (!_focus) Timeline(doc: doc, compact: compact),
                if (!_focus)
                  ListenableBuilder(
                    listenable: tools,
                    builder: (_, __) => _dock(compact: compact),
                  ),
              ]);
            },
          ),
        ),
      );

  Widget _bar({bool compact = false}) => Container(
        margin: EdgeInsets.fromLTRB(8, compact ? 2 : 6, 8, compact ? 1 : 4),
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: compact ? 0 : 2),
        decoration: BoxDecoration(
          color: P.graphite,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          Builder(
              builder: (ctx) => _btn(Icons.menu,
                  () => Scaffold.of(ctx).openDrawer(),
                  tip: 'Menu', compact: compact)),
          _btn(Icons.arrow_back, () async {
            await _save();
            if (mounted) Navigator.pop(context);
          }, tip: 'Voltar', compact: compact),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                doc.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          _btn(Icons.undo, doc.canUndo ? doc.undo : null,
              tip: 'Desfazer', compact: compact),
          _btn(Icons.redo, doc.canRedo ? doc.redo : null,
              tip: 'Refazer', compact: compact),
          _btn(Icons.fit_screen, () => fit.value++,
              tip: 'Ajustar à tela', compact: compact),
          _btn(Icons.layers_outlined, () => showLayersPanel(context, doc),
              tip: 'Camadas', compact: compact),
          _btn(Icons.ios_share, () => showExportPanel(context, doc),
              tip: 'Exportar', compact: compact),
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
    SwitchListTile(title: Text('Modo foco'), value: _focus, onChanged:(v){ setState(()=>_focus=v); }),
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
                label: v.toStringAsFixed(2),
                onChanged: (x) => tools.set(() => f(x)))),
      ]);

  Widget _toolButton(
          IconData icon, String label, VoidCallback onTap,
          {bool active = false, Color? tint, bool compact = false}) =>
      Padding(
        padding: const EdgeInsets.only(right: 6),
        child: AnimatedScale(
          scale: active ? 1.03 : 1,
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOut,
          child: Material(
            color: active ? P.violet.withOpacity(.22) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 170),
                width: compact ? 54 : 58,
                height: compact ? 42 : 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: active ? P.accent.withOpacity(.55) : Colors.transparent,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        icon,
                        key: ValueKey(active),
                        size: compact ? 18 : 20,
                        color: active ? P.accent : (tint ?? P.slate),
                      ),
                    ),
                    SizedBox(height: compact ? 1 : 3),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 8 : 9,
                        color: active ? P.text : P.slate,
                        fontWeight:
                            active ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _dock({bool compact = false}) {
    final b = tools.brush;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: EdgeInsets.fromLTRB(8, compact ? 1 : 4, 8, compact ? 3 : 8),
      padding: EdgeInsets.fromLTRB(10, compact ? 3 : 7, 10, compact ? 4 : 9),
      decoration: BoxDecoration(
        color: P.graphite.withOpacity(.98),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: P.slate.withOpacity(.16)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.16),
              blurRadius: 14,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: P.text,
                side: BorderSide(color: P.slate.withOpacity(.35)),
                alignment: Alignment.centerLeft,
                visualDensity:
                    compact ? VisualDensity.compact : VisualDensity.standard,
                padding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: compact ? 4 : 8,
                ),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => showBrushPanel(context, tools),
              icon: brushGlyph(b, color: P.violet, size: 19),
              label: Text(b.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 6),
          _btn(
            Icons.brush,
            _toggleEraser,
            on: b.erase,
            tip: 'Borracha',
            customIcon: EraserIcon(
              size: 20,
              color: b.erase ? P.accent : P.text,
            ),
            compact: compact,
          ),
          _btn(Icons.tune_rounded,
              () => setState(() => showSliders = !showSliders),
            compact: compact,
              on: showSliders,
              tip: tools.mode == Mode.fill
                  ? 'Ajustes do balde'
                  : 'Ajustes do pincel'),
          GestureDetector(
            onTap: _color,
            child: Tooltip(
              message: 'Cor do pincel',
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 34,
                height: 34,
                margin: const EdgeInsets.only(left: 5, right: 2),
                decoration: BoxDecoration(
                  color: tools.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: P.text.withOpacity(.8), width: 2),
                  boxShadow: [
                    BoxShadow(color: tools.color.withOpacity(.25), blurRadius: 8)
                  ],
                ),
              ),
            ),
          ),
        ]),
        SizedBox(height: compact ? 3 : 7),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _toolButton(
              Icons.format_color_fill,
              'Preencher',
              () {
                setState(() => showSliders = false);
                tools.set(() => tools.mode =
                    tools.mode == Mode.fill ? Mode.draw : Mode.fill);
              },
              active: tools.mode == Mode.fill,
              tint: const Color(0xFF79B9A6),
              compact: compact,
            ),
            _toolButton(
              Icons.colorize,
              'Conta-gotas',
              () => tools.set(() => tools.mode =
                  tools.mode == Mode.pick ? Mode.draw : Mode.pick),
              active: tools.mode == Mode.pick,
              tint: const Color(0xFFD8B768),
              compact: compact,
            ),
            _toolButton(
              Icons.palette_outlined,
              'Paletas',
              () => showPalettePanel(context, tools, pal),
              tint: const Color(0xFFD69AB8),
              compact: compact,
            ),
            _toolButton(
              Icons.horizontal_rule,
              'Linha',
              () => tools.set(() => tools.shape =
                  tools.shape == ShapeKind.line ? ShapeKind.none : ShapeKind.line),
              active: tools.shape == ShapeKind.line,
              tint: const Color(0xFF91B6D8),
              compact: compact,
            ),
            _toolButton(
              Icons.crop_square,
              'Retângulo',
              () => tools.set(() => tools.shape =
                  tools.shape == ShapeKind.rect ? ShapeKind.none : ShapeKind.rect),
              active: tools.shape == ShapeKind.rect,
              tint: const Color(0xFF91B6D8),
              compact: compact,
            ),
            _toolButton(
              Icons.circle_outlined,
              'Elipse',
              () => tools.set(() => tools.shape = tools.shape ==
                      ShapeKind.ellipse
                  ? ShapeKind.none
                  : ShapeKind.ellipse),
              active: tools.shape == ShapeKind.ellipse,
              tint: const Color(0xFF91B6D8),
              compact: compact,
            ),
            _toolButton(
              Icons.straighten,
              'Réguas',
              () => tools.set(() => tools.rulers = !tools.rulers),
              active: tools.rulers,
              tint: const Color(0xFF79B9A6),
              compact: compact,
            ),
          ]),
        ),
        if (showSliders) ...[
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

  void _color() => showAppBottomSheet(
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
