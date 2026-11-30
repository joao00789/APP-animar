import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/engine/document.dart';
import 'theme.dart';

class Timeline extends StatelessWidget {
  final Document doc;
  const Timeline({super.key, required this.doc});

  Widget _b(IconData i, VoidCallback? f, {bool on = false, String? tip}) => IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: tip,
      onPressed: f,
      icon: Icon(i, size: 22),
      style: IconButton.styleFrom(
          backgroundColor: on ? P.violet : Colors.transparent, foregroundColor: P.text));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([doc, doc.tick]),
        builder: (ctx, _) {
          final sel = doc.playing ? doc.playFrame : doc.cur;
          final th = 56.0, tw = th * doc.w / doc.h;
          return Container(
            color: P.bg,
            padding: const EdgeInsets.only(top: 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _b(Icons.skip_previous, () => doc.setFrame(math.max(0, doc.cur - 1)), tip: 'Anterior'),
                  _b(doc.playing ? Icons.pause : Icons.play_arrow, doc.togglePlay, on: doc.playing, tip: 'Reproduzir'),
                  _b(Icons.skip_next, () => doc.setFrame(math.min(doc.frames.length - 1, doc.cur + 1)), tip: 'Próximo'),
                  _b(Icons.repeat, () { doc.loop = !doc.loop; doc.changed(); }, on: doc.loop, tip: 'Loop'),
                  _b(Icons.layers, () => _onion(ctx), on: doc.onion.on, tip: 'Casca de cebola'),
                  TextButton(onPressed: () => _timing(ctx), child: Text('${doc.fps} fps')),
                  _b(Icons.add_box_outlined, doc.addFrame, tip: 'Novo quadro'),
                  _b(Icons.control_point_duplicate, () => doc.addFrame(dup: true), tip: 'Duplicar quadro'),
                  _b(Icons.copy, doc.copyFrame, tip: 'Copiar conteúdo'),
                  _b(Icons.paste, doc.pasteFrame, tip: 'Colar conteúdo'),
                  _b(Icons.delete_outline, () => doc.deleteFrame(doc.cur), tip: 'Excluir quadro'),
                ]),
              ),
              SizedBox(
                height: th + 14,
                child: ReorderableListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  buildDefaultDragHandles: true,
                  itemCount: doc.frames.length,
                  onReorder: (o, n) {
                    if (n > o) n -= 1;
                    if (o != n) doc.moveFrame(o, n);
                  },
                  itemBuilder: (_, i) => GestureDetector(
                    key: ValueKey(doc.frames[i].id),
                    onTap: () => doc.setFrame(i),
                    child: Container(
                      width: tw + 6,
                      margin: const EdgeInsets.only(right: 6, bottom: 4),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: i == sel ? P.accent : P.slate, width: 2)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Stack(children: [
                          Positioned.fill(child: CustomPaint(painter: _Th(doc, i))),
                          Positioned(
                              left: 3,
                              bottom: 1,
                              child: Text('${i + 1}${doc.frames[i].hold > 1 ? ' ×${doc.frames[i].hold}' : ''}',
                                  style: const TextStyle(fontSize: 10, color: Colors.black54))),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          );
        },
      );

  void _onion(BuildContext ctx) => showModalBottomSheet(
      context: ctx,
      builder: (_) => ListenableBuilder(
          listenable: doc,
          builder: (_, __) {
            final o = doc.onion;
            Widget s(String t, double v, double mn, double mx, void Function(double) f, {int? div}) => Row(children: [
                  SizedBox(width: 110, child: Text(t)),
                  Expanded(child: Slider(value: v, min: mn, max: mx, divisions: div, onChanged: (x) { f(x); doc.changed(); })),
                ]);
            Widget colors(Color cur, void Function(Color) f) => Row(children: [
                  for (final c in [0xFFB5657A, 0xFF5E9C84, 0xFF6C8FD0, 0xFFD0A24E, 0xFF9A7BD0])
                    GestureDetector(
                        onTap: () { f(Color(c)); doc.changed(); },
                        child: Container(
                            width: 28, height: 28, margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle,
                                border: Border.all(color: cur.value == c ? Colors.white : Colors.transparent, width: 2)))),
                ]);
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SwitchListTile(title: const Text('Casca de cebola'), value: o.on, onChanged: (v) { o.on = v; doc.changed(); }),
                s('Anteriores ${o.before}', o.before.toDouble(), 0, 4, (v) => o.before = v.round(), div: 4),
                s('Posteriores ${o.after}', o.after.toDouble(), 0, 4, (v) => o.after = v.round(), div: 4),
                s('Opacidade', o.opacity, .1, .8, (v) => o.opacity = v),
                Row(children: [const Text('Anteriores  '), colors(o.cBefore, (c) => o.cBefore = c)]),
                const SizedBox(height: 8),
                Row(children: [const Text('Posteriores '), colors(o.cAfter, (c) => o.cAfter = c)]),
              ]),
            );
          }));

  void _timing(BuildContext ctx) => showModalBottomSheet(
      context: ctx,
      builder: (_) => ListenableBuilder(
          listenable: doc,
          builder: (_, __) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    SizedBox(width: 130, child: Text('Quadros/s: ${doc.fps}')),
                    Expanded(child: Slider(value: doc.fps.toDouble(), min: 1, max: 30, divisions: 29, onChanged: (v) { doc.fps = v.round(); doc.changed(); })),
                  ]),
                  Row(children: [
                    SizedBox(width: 130, child: Text('Duração do quadro: ${doc.frames[doc.cur].hold}')),
                    Expanded(child: Slider(value: doc.frames[doc.cur].hold.toDouble(), min: 1, max: 12, divisions: 11, onChanged: (v) { doc.frames[doc.cur].hold = v.round(); doc.changed(); })),
                  ]),
                  Wrap(spacing: 8, children: [
                    for (final v in [.5, 1.0, 2.0])
                      ChoiceChip(label: Text('Velocidade ${v}x'), selected: doc.speed == v, onSelected: (_) { doc.speed = v; doc.changed(); }),
                  ]),
                ]),
              )));
}

class _Th extends CustomPainter {
  final Document d;
  final int i;
  _Th(this.d, this.i) : super(repaint: d);
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / d.w);
    paintDocument(c, d, frame: i);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => true;
}
