import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../core/engine/brush.dart';
import '../core/engine/document.dart';
import 'canvas_view.dart';
import 'layers_panel.dart';
import 'theme.dart';

class EditorScreen extends StatefulWidget {
  final int w, h;
  const EditorScreen({super.key, required this.w, required this.h});
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final doc = Document(widget.w, widget.h);
  final tools = ToolState();
  final fit = ValueNotifier<int>(0);
  bool showSliders = false;

  static const _icons = {
    Tool.pencil: (Icons.edit, 'Lápis'),
    Tool.ink: (Icons.draw, 'Nanquim'),
    Tool.eraser: (Icons.auto_fix_normal, 'Borracha'),
    Tool.softEraser: (Icons.auto_fix_high, 'Borracha suave'),
  };

  Widget _btn(IconData i, VoidCallback? f, {bool on = false, String? tip}) =>
      IconButton(
          tooltip: tip,
          onPressed: f,
          icon: Icon(i),
          style: IconButton.styleFrom(
              backgroundColor: on ? P.violet : Colors.transparent,
              foregroundColor: P.text,
              disabledForegroundColor: P.slate));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            ListenableBuilder(listenable: doc, builder: (_, __) => _bar()),
            Expanded(child: CanvasView(doc: doc, tools: tools, fit: fit)),
            ListenableBuilder(listenable: tools, builder: (_, __) => _dock()),
          ]),
        ),
      );

  Widget _bar() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(children: [
          _btn(Icons.arrow_back, () => Navigator.pop(context)),
          Expanded(
              child: Text('${doc.w} × ${doc.h}',
                  style: const TextStyle(color: P.slate))),
          _btn(Icons.undo, doc.canUndo ? doc.undo : null, tip: 'Desfazer'),
          _btn(Icons.redo, doc.canRedo ? doc.redo : null, tip: 'Refazer'),
          _btn(Icons.fit_screen, () => fit.value++, tip: 'Ajustar à tela'),
          _btn(Icons.layers_outlined, () => showLayersPanel(context, doc),
              tip: 'Camadas'),
        ]),
      );

  Widget _slider(String label, double v, double min, double max,
          void Function(double) f) =>
      Row(children: [
        SizedBox(
            width: 96,
            child: Text(label, style: const TextStyle(fontSize: 13))),
        Expanded(
            child: Slider(
                value: v, min: min, max: max, onChanged: (x) => tools.set(() => f(x)))),
      ]);

  Widget _dock() => Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        decoration: const BoxDecoration(
            color: P.graphite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            for (final e in _icons.entries)
              _btn(e.value.$1, () => tools.set(() => tools.tool = e.key),
                  on: tools.tool == e.key, tip: e.value.$2),
            const Spacer(),
            _btn(Icons.tune, () => setState(() => showSliders = !showSliders),
                on: showSliders, tip: 'Ajustes'),
            GestureDetector(
              onTap: _color,
              child: Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.only(left: 6),
                decoration: BoxDecoration(
                    color: tools.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: P.text, width: 2)),
              ),
            ),
          ]),
          if (showSliders) ...[
            _slider('Tamanho ${tools.size.round()}', tools.size, 1, 120,
                (v) => tools.size = v),
            _slider('Opacidade', tools.opacity, .05, 1, (v) => tools.opacity = v),
            _slider('Estabilizar', tools.stab, 0, .95, (v) => tools.stab = v),
          ],
        ]),
      );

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
