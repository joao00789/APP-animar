import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/brush/brush_def.dart';
import '../core/brush/brush_engine.dart';
import '../core/brush/tool_state.dart';
import 'studio_slider.dart';
import 'theme.dart';

const _cats = ['Lápis', 'Canetas', 'Pintura', 'Hachuras', 'Efeitos', 'Borrachas', 'Meus'];
const _neonColors = [
  0xFF00E5FF, 0xFFFF2D95, 0xFF9BFF3D, 0xFFFF8A1F, 0xFF8A4DFF, 0xFFFF2D2D
];

IconData toolIconForBrush(BrushDef brush) {
  if (brush.erase) {
    return switch (brush.id) {
      'soft_eraser' => Icons.blur_on,
      'sketch_eraser' => Icons.brush_outlined,
      'precision' => Icons.draw_outlined,
      _ => Icons.auto_fix_normal,
    };
  }
  return switch (brush.style) {
    Style.hard => Icons.edit_outlined,
    Style.soft => Icons.blur_on,
    Style.grain => Icons.grain,
    Style.watercolor => Icons.water_drop_outlined,
    Style.bristle => Icons.brush_outlined,
    Style.hatch => Icons.format_color_fill,
    Style.pixel => Icons.grid_on,
    Style.neon => Icons.auto_awesome,
    Style.smudge => Icons.blur_circular,
  };
}

IconData _categoryIcon(String category) => switch (category) {
      'Lápis' => Icons.edit_outlined,
      'Canetas' => Icons.draw_outlined,
      'Pintura' => Icons.brush_outlined,
      'Hachuras' => Icons.texture,
      'Efeitos' => Icons.auto_awesome,
      'Borrachas' => Icons.auto_fix_normal,
      _ => Icons.bookmark_border,
    };

void showBrushPanel(BuildContext context, ToolState t) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: P.graphite,
    builder: (_) => _Panel(t));

class _Panel extends StatefulWidget {
  final ToolState t;
  const _Panel(this.t);
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  late String cat = widget.t.brush.custom ? 'Meus' : widget.t.brush.cat;

  Widget _s(String label, double v, double min, double max, void Function(double) f) =>
      StudioSlider(
        label: label,
        value: v,
        min: min,
        max: max,
        compact: true,
        onChanged: (x) => widget.t.set(() => f(x)),
      );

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
          height: MediaQuery.of(context).size.height * .88,
          child: Column(children: [
            const SizedBox(height: 8),
            Container(width: 34, height: 4, decoration: BoxDecoration(color: P.slate.withOpacity(.6), borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Ferramentas de desenho', style: TextStyle(color: P.text, fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('Escolha um traço e ajuste o comportamento', style: TextStyle(color: P.slate, fontSize: 12)),
                ])),
                IconButton(tooltip: 'Fechar', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ]),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final c in _cats)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                          label: Text(c),
                          avatar: Icon(_categoryIcon(c), size: 16),
                          selected: cat == c,
                          selectedColor: P.violet.withOpacity(.32),
                          labelStyle: TextStyle(color: cat == c ? P.text : P.slate, fontSize: 12, fontWeight: cat == c ? FontWeight.w700 : FontWeight.w500),
                          side: BorderSide(color: cat == c ? P.accent.withOpacity(.7) : P.slate.withOpacity(.25)),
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
                  LayoutBuilder(builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 520 ? 4 : constraints.maxWidth >= 350 ? 3 : 2;
                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: columns,
                      childAspectRatio: constraints.maxWidth < 350 ? 1.45 : 1.28,
                      mainAxisSpacing: 9,
                      crossAxisSpacing: 9,
                      children: [for (final e in list) _tile(t, e)],
                    );
                  }),
                  const SizedBox(height: 12),
                  Text(b.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  _s('Espessura', b.size, 1, 150, (v) => b.size = v),
                  _s('Opacidade', b.opacity, .05, 1, (v) => b.opacity = v),
                  if (b.style != Style.neon)
                    _s('Fluxo', b.flow, .02, 1, (v) => b.flow = v),
                  _s('Suavização', b.smooth, 0, .95, (v) => b.smooth = v),
                  _s('Dureza', b.hardness, 0, 1, (v) => b.hardness = v),
                  _s('Espaçamento', b.spacing, .03, 1, (v) => b.spacing = v),
                  _s('Textura', b.texture, 0, 1, (v) => b.texture = v),
                  _s('Densidade', b.density, .2, 2, (v) => b.density = v),
                  _s('Rotação', b.rotation, 0, math.pi, (v) => b.rotation = v),
                  if (b.style == Style.hatch)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilterChip(
                        avatar: const Icon(Icons.grid_4x4, size: 17),
                        label: const Text('Hachura cruzada'),
                        selected: b.hatchCross,
                        selectedColor: P.violet.withOpacity(.35),
                        onSelected: (v) => t.set(() => b.hatchCross = v),
                      ),
                    ),
                  _s('Pressão (tamanho)', b.pressSize, 0, 1, (v) => b.pressSize = v),
                  _s('Pressão (fluxo)', b.pressFlow, 0, 1, (v) => b.pressFlow = v),
                  if (b.style != Style.neon && b.style != Style.smudge)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Tooltip(
                        message: 'Desative para manter a opacidade constante dentro de cada traço.',
                        child: FilterChip(
                          avatar: Icon(
                            b.accumulate ? Icons.opacity : Icons.opacity_outlined,
                            size: 17,
                          ),
                          label: Text(b.accumulate ? 'Acúmulo de tinta' : 'Traço uniforme'),
                          selected: b.accumulate,
                          selectedColor: P.violet.withOpacity(.35),
                          onSelected: (v) => t.set(() => b.accumulate = v),
                        ),
                      ),
                    ),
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
              color: e.erase ? P.graphite : const Color(0xFFF4F2EF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: t.brush.id == e.id ? P.accent : Colors.transparent, width: 2)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(children: [
              Positioned.fill(
                  child: e.erase
                      ? Icon(toolIconForBrush(e), color: P.text, size: 34)
                      : CustomPaint(painter: _Prev(e, t.color, t.color2))),
              Positioned(
                right: 5,
                top: 5,
                child: Container(
                  width: 23,
                  height: 23,
                  decoration: BoxDecoration(
                    color: e.erase ? P.bg : Colors.white.withOpacity(.86),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    toolIconForBrush(e),
                    size: 15,
                    color: e.erase ? P.text : P.graphite,
                  ),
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
