import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/brush/brush_def.dart';
import '../core/brush/brush_engine.dart';
import '../core/brush/tool_state.dart';
import 'eraser_icon.dart';
import 'theme.dart';

const _cats = ['Lápis', 'Tinta', 'Pintura', 'Efeitos', 'Borrachas', 'Meus'];
const _neonColors = [
  0xFF00E5FF, 0xFFFF2D95, 0xFF9BFF3D, 0xFFFF8A1F, 0xFF8A4DFF, 0xFFFF2D2D
];

IconData brushIcon(BrushDef brush) {
  return switch (brush.id) {
    'pencil' => Icons.edit,
    'mech' => Icons.edit_outlined,
    'sketch' => Icons.draw,
    'ink' => Icons.draw_outlined,
    'tech' => Icons.border_color,
    'marker' => Icons.border_color_outlined,
    'air' => Icons.air,
    'water' => Icons.water_drop_outlined,
    'oil' => Icons.brush,
    'acrylic' => Icons.brush_outlined,
    'softb' => Icons.blur_on,
    'hardb' => Icons.brush,
    'texture' => Icons.texture,
    'pixel' => Icons.grid_4x4,
    'neon' => Icons.bolt,
    'smudge' => Icons.blur_circular,
    _ => Icons.brush_outlined,
  };
}

Widget brushGlyph(BrushDef brush, {required Color color, double size = 20}) =>
    brush.erase
        ? EraserIcon(size: size, color: color)
        : Icon(brushIcon(brush), color: color, size: size);

void showBrushPanel(BuildContext context, ToolState t) => showAppBottomSheet(
    context: context, isScrollControlled: true, builder: (_) => _Panel(t));

class _Panel extends StatefulWidget {
  final ToolState t;
  const _Panel(this.t);
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  late String cat = widget.t.brush.custom ? 'Meus' : widget.t.brush.cat;

  Widget _s(String label, double v, double min, double max, void Function(double) f) =>
      Row(children: [
        SizedBox(width: 104, child: Text(label, style: const TextStyle(fontSize: 13))),
        Expanded(
            child: Slider(
                value: v.clamp(min, max),
                min: min,
                max: max,
                label: v.toStringAsFixed(2),
                onChanged: (x) => widget.t.set(() => f(x)))),
      ]);

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return ListenableBuilder(
      listenable: t,
      builder: (_, __) {
        final b = t.brush;
        final list = cat == 'Meus'
            ? t.custom
            : builtinBrushes.where((e) => e.cat == cat).toList();
        return SizedBox(
          height: MediaQuery.of(context).size.height * .85,
          child: Column(children: [
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final c in _cats)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                          label: Text(c),
                          selected: cat == c,
                          selectedColor: P.violet,
                          onSelected: (_) => setState(() => cat = c)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  if (list.isEmpty)
                    Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Nenhum pincel aqui ainda.',
                            style: TextStyle(color: P.slate))),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    childAspectRatio: 1.35,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    children: [for (final e in list) _tile(t, e)],
                  ),
                  const SizedBox(height: 12),
                  Text(b.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  _s('Espessura', b.size, 1, 150, (v) => b.size = v),
                  _s('Opacidade', b.opacity, .05, 1, (v) => b.opacity = v),
                  if (b.style != Style.neon && b.style != Style.smudge || b.style == Style.smudge)
                    _s('Fluxo', b.flow, .02, 1, (v) => b.flow = v),
                  _s('Suavização', b.smooth, 0, .95, (v) => b.smooth = v),
                  _s('Dureza', b.hardness, 0, 1, (v) => b.hardness = v),
                  _s('Espaçamento', b.spacing, .03, 1, (v) => b.spacing = v),
                  _s('Textura', b.texture, 0, 1, (v) => b.texture = v),
                  _s('Densidade', b.density, .2, 2, (v) => b.density = v),
                  _s('Rotação', b.rotation, 0, math.pi, (v) => b.rotation = v),
                  _s('Pressão (tamanho)', b.pressSize, 0, 1, (v) => b.pressSize = v),
                  _s('Pressão (fluxo)', b.pressFlow, 0, 1, (v) => b.pressFlow = v),
                  if (b.erase) _s('Intensidade', b.strength, .05, 1, (v) => b.strength = v),
                  if (b.style == Style.neon) ...[
                    _s('Brilho', b.glow, 0, 1, (v) => b.glow = v),
                    _s('Halo', b.halo, .1, 1.5, (v) => b.halo = v),
                    Row(children: [
                      const Text('Cor secundária', style: TextStyle(fontSize: 13)),
                      const SizedBox(width: 8),
                      IconButton(
                          icon: Icon(Icons.block, color: t.color2 == null ? P.accent : P.slate),
                          onPressed: () => t.set(() => t.color2 = null)),
                      for (final c in _neonColors)
                        GestureDetector(
                          onTap: () => t.set(() => t.color2 = Color(c)),
                          child: Container(
                            width: 26,
                            height: 26,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                                color: Color(c),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: t.color2?.value == c ? Colors.white : Colors.transparent,
                                    width: 2)),
                          ),
                        ),
                    ]),
                  ],
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                        child: OutlinedButton.icon(
                            onPressed: t.saveCurrent,
                            icon: const Icon(Icons.bookmark_add_outlined),
                            label: Text('Salvar como meu pincel'))),
                    if (b.custom) ...[
                      const SizedBox(width: 8),
                      IconButton(
                          tooltip: 'Excluir',
                          onPressed: () => t.removeCustom(b),
                          icon: const Icon(Icons.delete_outline)),
                    ],
                  ]),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }

  Widget _tile(ToolState t, BrushDef e) => GestureDetector(
        onTap: () => t.select(e),
        child: Container(
          decoration: BoxDecoration(
            color: e.erase ? P.graphite : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: t.brush.id == e.id ? P.accent : P.slate.withOpacity(.22),
              width: t.brush.id == e.id ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(children: [
              Positioned.fill(
                  child: e.erase
                      ? Center(
                          child: brushGlyph(e, color: P.text, size: 32),
                        )
                      : CustomPaint(painter: _Prev(e, t.color, t.color2))),
              if (!e.erase)
                Positioned(
                  top: 5,
                  left: 7,
                  child: brushGlyph(
                    e,
                    size: 17,
                    color: const Color(0xFF30343B).withOpacity(.78),
                  ),
                ),
              Positioned(
                  left: 6,
                  bottom: 4,
                  right: 6,
                  child: Text(e.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11,
                          color: e.erase ? P.text : const Color(0xFF30343B)))),
            ]),
          ),
        ),
      );
}

class _Prev extends CustomPainter {
  final BrushDef d;
  final Color col;
  final Color? c2;
  _Prev(this.d, this.col, this.c2);
  @override
  void paint(Canvas c, Size s) {
    final def = d.copy()
      ..size = math.min(d.size, 14)
      ..opacity = 1;
    final st = LiveStroke(def, col, c2);
    for (var i = 0; i <= 28; i++) {
      final f = i / 28;
      st.pts.add(StrokePoint(
          Offset(10 + (s.width - 20) * f, s.height * .4 + math.sin(f * 6.28) * s.height * .16),
          .3 + .7 * math.sin(f * 3.14)));
    }
    paintStroke(c, Offset.zero & s, st);
  }

  @override
  bool shouldRepaint(covariant _Prev o) => o.col != col || o.c2 != c2 || o.d != d;
}
