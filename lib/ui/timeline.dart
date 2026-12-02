import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/engine/document.dart';
import 'theme.dart';

class Timeline extends StatelessWidget {
  final Document doc;
  final bool compact;
  const Timeline({super.key, required this.doc, this.compact = false});

  Widget _b(IconData i, VoidCallback? f,
          {bool on = false, String? tip}) =>
      IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: tip,
      onPressed: f,
      icon: Icon(i, size: compact ? 19 : 22),
      style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: compact ? const Size(36, 36) : const Size(40, 40),
          backgroundColor: on ? P.violet.withOpacity(.9) : Colors.transparent, foregroundColor: P.text));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([doc, doc.tick]),
        builder: (ctx, _) {
          final sel = doc.playing ? doc.playFrame : doc.cur;
          final th = compact ? 34.0 : 58.0;
          final tw = math.max(42.0, th * doc.w / doc.h);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            color: P.bg,
            padding: EdgeInsets.only(top: compact ? 0 : 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _b(Icons.skip_previous, () => doc.setFrame(math.max(0, doc.cur - 1)), tip: 'Anterior'),
                  _b(doc.playing ? Icons.pause_circle_filled : Icons.play_circle_fill, doc.togglePlay, on: doc.playing, tip: 'Reproduzir'),
                  _b(Icons.skip_next, () => doc.setFrame(math.min(doc.frames.length - 1, doc.cur + 1)), tip: 'Próximo'),
                  _b(Icons.repeat, () { doc.loop = !doc.loop; doc.changed(); }, on: doc.loop, tip: 'Loop'),
                  _b(Icons.layers, () => _onion(ctx), on: doc.onion.on, tip: 'Casca de cebola'),
                  const SizedBox(width:4),
                  ChoiceChip(label: Text('${doc.fps} fps'), selected: false, onSelected: (_)=>_timing(ctx)),
                  const SizedBox(width:4),
                  ChoiceChip(label: Text('Quadro ${sel+1}/${doc.frames.length}'), selected: true, selectedColor: P.violet.withOpacity(.35), onSelected: (_)=>_framePicker(ctx)),
                  _b(Icons.add_box_outlined, doc.addFrame, tip: 'Novo quadro'),
                  _b(Icons.control_point_duplicate, () => doc.addFrame(dup: true), tip: 'Duplicar quadro'),
                  _b(Icons.copy, doc.copyFrame, tip: 'Copiar conteúdo'),
                  _b(Icons.paste, doc.pasteFrame, tip: 'Colar conteúdo'),
                  _b(Icons.delete_outline, () => doc.deleteFrame(doc.cur), tip: 'Excluir quadro'),
                ]),
              ),
              SizedBox(
                height: th + (compact ? 12 : 18),
                child: ReorderableListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  buildDefaultDragHandles: false,
                  itemCount: doc.frames.length,
                  onReorder: (o, n) { if (n > o) n -= 1; if (o != n) doc.moveFrame(o, n); },
                  itemBuilder: (_, i) => ReorderableDelayedDragStartListener(
                    key: ValueKey(doc.frames[i].id),
                    index: i,
                    child: GestureDetector(
                      onTap: () => doc.setFrame(i),
                      onLongPress: ()=>_frameMenu(ctx, i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: tw + 8,
                        margin: const EdgeInsets.only(right: 6, bottom: 4),
                        decoration: BoxDecoration(
                            color: i==sel?P.violet.withOpacity(.15):Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: i == sel ? P.accent : P.slate.withOpacity(.7), width: i==sel?2:1)),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Stack(children: [
                            Positioned.fill(child: CustomPaint(painter: _Th(doc, i))),
                            Positioned(left: 3, top: 2, child: Container(padding: const EdgeInsets.symmetric(horizontal:4,vertical:1), decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(6)), child: Text('${i + 1}', style: const TextStyle(fontSize: 10, color: Colors.white)))),
                            if (doc.frames[i].hold>1) Positioned(right:3,bottom:2,child: Container(padding: const EdgeInsets.symmetric(horizontal:4,vertical:1), decoration: BoxDecoration(color:P.accent.withOpacity(.85), borderRadius: BorderRadius.circular(6)), child: Text('x${doc.frames[i].hold}', style: TextStyle(fontSize:10,color:P.bg,fontWeight:FontWeight.w700)))),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          );
        },
      );

  void _framePicker(BuildContext ctx) {
    showAppBottomSheet(context: ctx, builder: (_)=>SizedBox(height:320, child: Column(children:[
      const SizedBox(height:12), const Text('Ir para quadro', style: TextStyle(fontWeight:FontWeight.w600)),
      Expanded(child: GridView.builder(padding: const EdgeInsets.all(12), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, mainAxisSpacing:8, crossAxisSpacing:8), itemCount: doc.frames.length, itemBuilder: (_,i)=>InkWell(onTap:(){ doc.setFrame(i); Navigator.pop(ctx); }, child: Container(alignment: Alignment.center, decoration: BoxDecoration(color: i==doc.cur?P.violet:P.graphite, borderRadius: BorderRadius.circular(10)), child: Text('${i+1}'))))),
    ])));
  }

  void _frameMenu(BuildContext ctx, int i) => showAppBottomSheet(context: ctx, builder: (_)=>Column(mainAxisSize: MainAxisSize.min, children:[
    ListTile(leading: const Icon(Icons.copy), title: const Text('Duplicar aqui'), onTap:(){ Navigator.pop(ctx); doc.setFrame(i); doc.addFrame(dup:true); }),
    ListTile(leading: const Icon(Icons.timelapse), title: const Text('Duração do quadro'), onTap:(){ Navigator.pop(ctx); doc.setFrame(i); _timing(ctx); }),
    ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Excluir quadro'), onTap:(){ Navigator.pop(ctx); doc.deleteFrame(i); }),
  ]));

  void _onion(BuildContext ctx) => showAppBottomSheet(
      context: ctx,
      builder: (_) => ListenableBuilder(
          listenable: doc,
          builder: (_, __) {
            final o = doc.onion;
            Widget s(String t, double v, double mn, double mx, void Function(double) f, {int? div}) => Row(children: [
                  SizedBox(width: 110, child: Text(t)),
                  Expanded(child: Slider(value: v, min: mn, max: mx, divisions: div, label: v.toStringAsFixed(2), onChanged: (x) { f(x); doc.changed(); })),
                ]);
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SwitchListTile(title: const Text('Casca de cebola'), value: o.on, onChanged: (v) { o.on = v; doc.changed(); }),
                s('Anteriores ${o.before}', o.before.toDouble(), 0, 4, (v) => o.before = v.round(), div: 4),
                s('Posteriores ${o.after}', o.after.toDouble(), 0, 4, (v) => o.after = v.round(), div: 4),
                s('Opacidade', o.opacity, .1, .8, (v) => o.opacity = v),
              ]),
            );
          }));

  void _timing(BuildContext ctx) => showAppBottomSheet(
      context: ctx,
      builder: (_) => ListenableBuilder(
          listenable: doc,
          builder: (_, __) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Timing', style: TextStyle(fontWeight:FontWeight.w600)),
                  Row(children: [SizedBox(width: 130, child: Text('FPS: ${doc.fps}')), Expanded(child: Slider(value: doc.fps.toDouble(), min: 1, max: 30, divisions: 29, label: '${doc.fps} fps', onChanged: (v) { doc.fps = v.round(); doc.changed(); }))]),
                  Row(children: [SizedBox(width: 130, child: Text('Hold quadro: ${doc.frames[doc.cur].hold}')), Expanded(child: Slider(value: doc.frames[doc.cur].hold.toDouble(), min: 1, max: 12, divisions: 11, label: '${doc.frames[doc.cur].hold} quadros', onChanged: (v) { doc.frames[doc.cur].hold = v.round(); doc.changed(); }))]),
                  Wrap(spacing: 8, children: [for (final v in [.5, 1.0, 2.0]) ChoiceChip(label: Text('${v}x'), selected: doc.speed == v, selectedColor: P.violet, onSelected: (_) { doc.speed = v; doc.changed(); })]),
                ]),
              )));
}

class _Th extends CustomPainter {
  final Document d;
  final int i;
  _Th(this.d, this.i) : super(repaint: d);
  @override
  void paint(Canvas c, Size s) { c.save(); c.scale(s.width / d.w); paintDocument(c, d, frame: i); c.restore(); }
  @override
  bool shouldRepaint(covariant CustomPainter o) => true;
}
