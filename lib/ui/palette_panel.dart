import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';
import '../core/brush/tool_state.dart';
import '../core/color/harmony.dart';
import '../core/fill/gradient_model.dart';
import '../core/palette/palette_state.dart';
import 'color_wheel.dart';
import 'theme.dart';

void showPalettePanel(BuildContext c, ToolState t, PaletteState p) =>
    showAppBottomSheet(
        context: c, isScrollControlled: true, builder: (_) => _Pal(t, p));

class _Pal extends StatefulWidget {
  final ToolState t;
  final PaletteState p;
  const _Pal(this.t, this.p);
  @override
  State<_Pal> createState() => _PalState();
}

class _PalState extends State<_Pal> {
  bool grid = true;
  int tab = 0; // 0 basic, 1 gradient, 2 pattern
  ToolState get t => widget.t;
  PaletteState get p => widget.p;

  Future<String?> _ask(String title, String init) {
    final c = TextEditingController(text: init);
    return showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
              title: Text(title),
              content: TextField(controller: c, autofocus: true),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('OK')),
              ],
            ));
  }

  Future<Color?> _pick(Color init) {
    var cur = init;
    return showDialog<Color>(
        context: context,
        builder: (_) => AlertDialog(
              content: SingleChildScrollView(
                  child: ColorPicker(
                      pickerColor: init,
                      onColorChanged: (v) => cur = v,
                      hexInputBar: true,
                      enableAlpha: false,
                      labelTypes: const [ColorLabelType.rgb, ColorLabelType.hsv, ColorLabelType.hsl])),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                FilledButton(onPressed: () => Navigator.pop(context, cur), child: const Text('OK')),
              ],
            ));
  }

  void _menu(int i) => showAppBottomSheet(
      context: context,
      builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Editar cor'),
                onTap: () async {
                  Navigator.pop(context);
                  final c = await _pick(Color(p.cur.colors[i]));
                  if (c != null) p.edit(i, c);
                }),
            ListTile(
                leading: const Icon(Icons.copy),
                title: Text('Copiar ${hex(Color(p.cur.colors[i]))}'),
                onTap: () { Clipboard.setData(ClipboardData(text: hex(Color(p.cur.colors[i])))); Navigator.pop(context); }),
            ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remover'),
                onTap: () { p.removeAt(i); Navigator.pop(context); }),
          ]));

  Future<void> _extractFromImage() async {
    ui.Codec? codec;
    ui.Image? image;
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 200, maxHeight: 200);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      image = frame.image;
      final bd = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (bd == null) {
        throw StateError('Não foi possível ler os pixels da imagem.');
      }
      final colors = PaletteState.extractFromRgba(bd.buffer.asUint8List());
      if (colors.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não foram encontradas cores na imagem.')),
          );
        }
        return;
      }
      p.create('Da imagem', colors);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paleta criada a partir da imagem.')),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Falha ao extrair cores da imagem: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Não foi possível extrair cores desta imagem.')),
        );
      }
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  Widget _sw(Color c, VoidCallback tap, [VoidCallback? long]) => GestureDetector(
      onTap: tap,
      onLongPress: long,
      child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: t.color == c ? Colors.white : P.slate, width: t.color == c ? 2 : 1))));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([t, p]),
        builder: (_, __) {
          if (p.list.isEmpty) return const SizedBox(height: 120);
          final cs = p.cur.colors;
          return SizedBox(
            height: MediaQuery.of(context).size.height * .8,
            child: ListView(padding: const EdgeInsets.all(14), children: [
              Row(children: [
                for (final e in ['Basic','Gradient','Pattern'].asMap().entries)
                  Padding(padding: const EdgeInsets.only(right:8), child: ChoiceChip(label: Text(e.value), selected: tab==e.key, selectedColor: P.violet, onSelected: (_)=>setState(()=>tab=e.key))),
              ]),
              const SizedBox(height:8),
              if (tab == 0) ...[
              SizedBox(
                height: 40,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (var i = 0; i < p.list.length; i++)
                    Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                            avatar: CircleAvatar(backgroundColor: Color(p.list[i].tint), radius: 6),
                            label: Text(p.list[i].name + (p.list[i].global ? '' : ' •proj')),
                            selected: p.sel == i,
                            selectedColor: P.violet,
                            onSelected: (_) { p.sel = i; p.bump(); })),
                  ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: const Text('Nova'),
                      onPressed: () async {
                        final n = await _ask('Nome da paleta', 'Nova paleta');
                        if (n != null && n.isNotEmpty) p.create(n);
                      }),
                  const SizedBox(width:8),
                  ActionChip(
                      avatar: const Icon(Icons.folder_open, size: 16),
                      label: Text('Nova (projeto)'),
                      onPressed: () async {
                        final n = await _ask('Paleta do projeto', 'Paleta projeto');
                        if (n != null && n.isNotEmpty) p.createProject(n);
                      }),
                ]),
              ),
              Row(children: [
                IconButton(tooltip: 'Adicionar cor atual', icon: const Icon(Icons.add_circle_outline), onPressed: () => p.addColor(t.color)),
                IconButton(tooltip: 'Extrair de imagem', icon: const Icon(Icons.image_outlined), onPressed: _extractFromImage),
                IconButton(
                    tooltip: 'Renomear',
                    icon: const Icon(Icons.drive_file_rename_outline),
                    onPressed: () async {
                      final n = await _ask('Renomear', p.cur.name);
                      if (n != null && n.isNotEmpty) p.rename(n);
                    }),
                IconButton(tooltip: 'Duplicar', icon: const Icon(Icons.copy_all_outlined), onPressed: p.duplicate),
                IconButton(tooltip: 'Excluir', icon: const Icon(Icons.delete_outline), onPressed: p.delete),
                const Spacer(),
                IconButton(tooltip: 'Copiar paleta (JSON)', icon: const Icon(Icons.upload_outlined), onPressed: () => Clipboard.setData(ClipboardData(text: p.export()))),
                IconButton(tooltip: 'Colar paleta (JSON)', icon: const Icon(Icons.download_outlined), onPressed: () async { final d = await Clipboard.getData('text/plain'); if (d?.text != null) p.import(d!.text!); }),
                IconButton(tooltip: grid ? 'Lista' : 'Grade', icon: Icon(grid ? Icons.view_list : Icons.grid_view), onPressed: () => setState(() => grid = !grid)),
              ]),
              if (cs.isEmpty)
                Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Paleta vazia. Toque em + para adicionar a cor atual.', style: TextStyle(color: P.slate))),
              if (grid)
                SizedBox(
                  height: mathMax(60, ((cs.length/6).ceil()*52).toDouble()),
                  child: ReorderableWrapOrGrid(colors: cs, onTap: (i)=>t.set(()=>t.color=Color(cs[i])), onLong:(i)=>_menu(i), onReorder: p.reorder, selected: t.color),
                )
              else
                ReorderableListView.builder(
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: true, itemCount: cs.length,
                  onReorder: p.reorder,
                  itemBuilder: (_, i)=>ListTile(
                    key: ValueKey('c$i-${cs[i]}'),
                    dense: true,
                    leading: _sw(Color(cs[i]), () => t.set(() => t.color = Color(cs[i]))),
                    title: Text(hex(Color(cs[i]))),
                    onTap: () => t.set(() => t.color = Color(cs[i])),
                    trailing: IconButton(icon: const Icon(Icons.more_vert), onPressed: () => _menu(i)),
                  ),
                ),
              const SizedBox(height: 16),
              const Text('Gerar a partir da cor atual', style: TextStyle(fontWeight: FontWeight.w600)),
              Wrap(spacing: 8, children: [
                for (final e in harmonies.entries)
                  ActionChip(label: Text(e.key), onPressed: () => p.create('${e.key} ${hex(t.color)}', e.value(t.color))),
              ]),
              const SizedBox(height: 16),
              const Text('Recentes (segure para salvar na paleta)', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in t.history) _sw(c, () => t.set(() => t.color = c), () => p.addColor(c)),
              ]),
              const SizedBox(height: 16),
              const Text('Color Wheel', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ColorWheel(color: t.color, onChanged: (c)=>t.set(()=>t.color=c)),
              ] else if (tab == 1) ...[
                _GradientTab(tools: t),
              ] else ...[
                _PatternTab(tools: t),
              ],
            ]),
          );
        },
      );
}


double mathMax(double a, double b) => a > b ? a : b;

class ReorderableWrapOrGrid extends StatelessWidget {
  final List<int> colors; final void Function(int) onTap; final void Function(int) onLong; final void Function(int,int) onReorder; final Color selected;
  const ReorderableWrapOrGrid({super.key, required this.colors, required this.onTap, required this.onLong, required this.onReorder, required this.selected});
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, mainAxisSpacing: 8, crossAxisSpacing: 8),
      itemCount: colors.length,
      itemBuilder: (_, i) => LongPressDraggable<int>(
        data: i,
        feedback: Material(color: Colors.transparent, child: _box(Color(colors[i]), selected==Color(colors[i]))),
        childWhenDragging: Opacity(opacity: .3, child: _box(Color(colors[i]), selected==Color(colors[i]))),
        child: DragTarget<int>(
          onAcceptWithDetails: (d) => onReorder(d.data, i),
          builder: (_, __, ___) => GestureDetector(onTap: ()=>onTap(i), onLongPress: ()=>onLong(i), child: _box(Color(colors[i]), selected==Color(colors[i]))),
        ),
      ),
    );
  }
  Widget _box(Color c, bool sel) => Container(width:44,height:44, decoration: BoxDecoration(color:c,borderRadius:BorderRadius.circular(10), border: Border.all(color: sel?Colors.white:P.slate, width: sel?2:1)));
}

class _GradientTab extends StatefulWidget {
  final ToolState tools;
  const _GradientTab({required this.tools});

  @override
  State<_GradientTab> createState() => _GradientTabState();
}

class _GradientTabState extends State<_GradientTab> {
  GradStop? selected;

  @override
  void initState() {
    super.initState();
    selected = widget.tools.grad.stops.first;
  }

  Future<void> _editColor(GradStop stop) async {
    var color = stop.color;
    final result = await showDialog<Color>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cor do ponto'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: color,
            onColorChanged: (value) => color = value,
            enableAlpha: true,
            hexInputBar: true,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, color),
              child: const Text('Aplicar')),
        ],
      ),
    );
    if (result != null) {
      widget.tools.set(() => stop.color = result);
    }
  }

  void _addStop() {
    final gradient = widget.tools.grad;
    final stops = gradient.stops..sort((a, b) => a.pos.compareTo(b.pos));
    var gapIndex = 0;
    var largestGap = -1.0;
    for (var i = 0; i < stops.length - 1; i++) {
      final gap = stops[i + 1].pos - stops[i].pos;
      if (gap > largestGap) {
        largestGap = gap;
        gapIndex = i;
      }
    }
    final left = stops[gapIndex];
    final right = stops[gapIndex + 1];
    final stop = GradStop(
      (left.pos + right.pos) / 2,
      Color.lerp(left.color, right.color, .5)!,
    );
    widget.tools.set(() {
      gradient.stops.add(stop);
      gradient.stops.sort((a, b) => a.pos.compareTo(b.pos));
    });
    setState(() => selected = stop);
  }

  void _removeStop() {
    final stops = widget.tools.grad.stops;
    final stop = selected;
    if (stops.length <= 2 || stop == null) return;
    final index = stops.indexOf(stop);
    final replacement = stops[index == 0 ? 1 : index - 1];
    widget.tools.set(() => stops.remove(stop));
    setState(() => selected = replacement);
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: widget.tools, builder: (_, __) {
        final tools = widget.tools;
        final fill = tools.fill;
        final gradient = tools.grad;
        final stops = gradient.stops
          ..sort((a, b) => a.pos.compareTo(b.pos));
        if (!stops.contains(selected)) selected = stops.first;
        final current = selected!;
        final degrees = (gradient.angle * 180 / math.pi) % 360;
        final preview = gradient.radial
            ? RadialGradient(
                colors: [for (final stop in stops) stop.color],
                stops: [
                  for (final stop in stops)
                    stop.pos.clamp(0.0, 1.0).toDouble()
                ],
              )
            : LinearGradient(
                colors: [for (final stop in stops) stop.color],
                stops: [
                  for (final stop in stops)
                    stop.pos.clamp(0.0, 1.0).toDouble()
                ],
                transform: GradientRotation(gradient.angle),
              );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Usar gradiente no balde'),
              value: fill.gradient,
              onChanged: (value) =>
                  tools.set(() => fill.gradient = value),
            ),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Linear'),
                  selected: !gradient.radial,
                  selectedColor: P.violet.withOpacity(.24),
                  onSelected: (_) =>
                      tools.set(() => gradient.radial = false),
                ),
                ChoiceChip(
                  label: const Text('Radial'),
                  selected: gradient.radial,
                  selectedColor: P.violet.withOpacity(.24),
                  onSelected: (_) =>
                      tools.set(() => gradient.radial = true),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(
                  child: Text('Pontos de cor',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                IconButton(
                  tooltip: 'Adicionar ponto no maior intervalo',
                  onPressed: _addStop,
                  icon: const Icon(Icons.add_circle_outline),
                ),
                IconButton(
                  tooltip: 'Remover ponto selecionado',
                  onPressed: stops.length > 2 ? _removeStop : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            SizedBox(
              height: 82,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: stops.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final stop = stops[index];
                  final isSelected = identical(stop, current);
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => selected = stop),
                    onLongPress: () => _editColor(stop),
                    child: Container(
                      width: 62,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? P.violet.withOpacity(.16)
                            : P.bg.withOpacity(.45),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? P.violet
                              : P.slate.withOpacity(.25),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: stop.color,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: P.slate.withOpacity(.5)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('${(stop.pos * 100).round()}%',
                              style: const TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Posição do ponto · ${(current.pos * 100).round()}%',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _editColor(current),
                  icon: const Icon(Icons.color_lens_outlined, size: 18),
                  label: const Text('Editar cor'),
                ),
              ],
            ),
            Slider(
              value: current.pos.clamp(0.0, 1.0).toDouble(),
              min: 0,
              max: 1,
              divisions: 100,
              label: '${(current.pos * 100).round()}%',
              onChanged: (value) {
                tools.set(() {
                  current.pos = value;
                  stops.sort((a, b) => a.pos.compareTo(b.pos));
                });
                setState(() => selected = current);
              },
            ),
            if (!gradient.radial)
              Row(
                children: [
                  Expanded(
                    child: Text('Direção · ${degrees.round()}°',
                        style: const TextStyle(fontSize: 13)),
                  ),
                  Icon(Icons.rotate_90_degrees_ccw,
                      size: 18, color: P.slate),
                ],
              ),
            if (!gradient.radial)
              Slider(
                value: gradient.angle,
                min: 0,
                max: math.pi * 2,
                divisions: 360,
                label: '${degrees.round()}°',
                onChanged: (value) =>
                    tools.set(() => gradient.angle = value),
              ),
            Container(
              height: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: preview,
                border: Border.all(color: P.slate.withOpacity(.35)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Toque em um ponto para selecioná-lo; mantenha pressionado para editar sua cor e transparência.',
              style: TextStyle(color: P.slate, fontSize: 12, height: 1.4),
            ),
          ],
        );
      });
}

class _PatternTab extends StatelessWidget {
  final ToolState tools; const _PatternTab({required this.tools});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: tools, builder: (_,__){
    final pats = ['none','dots','lines','grid','checker','diag','cross','diamonds'];
    final names = {'none':'Sólido','dots':'Pontos','lines':'Linhas','grid':'Grade','checker':'Xadrez','diag':'Diagonal','cross':'Cruz','diamonds':'Losangos'};
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
      SwitchListTile(dense:true, title: Text('Usar padrão no balde'), value: tools.fill.pattern!='none', onChanged:(v)=>tools.set(()=>tools.fill.pattern=v?'dots':'none')),
      Wrap(spacing:8, runSpacing:8, children:[for(final p in pats.where((x)=>x!='none')) ChoiceChip(label: Text(names[p]!), selected: tools.fill.pattern==p, selectedColor:P.violet, onSelected: (_)=>tools.set((){tools.fill.pattern=p;}))]),
      const SizedBox(height:8),
      Row(children:[const SizedBox(width:100,child:Text('Escala')), Expanded(child: Slider(value: tools.fill.patternScale, min:6, max:64, label: '${tools.fill.patternScale.round()} px', onChanged:(v)=>tools.set(()=>tools.fill.patternScale=v)))]),
      Container(height:56, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: P.graphite), child: Center(child: Text(tools.fill.pattern=='none'?'Selecione um padrão':'Padrão: ${names[tools.fill.pattern]??tools.fill.pattern}', style: TextStyle(color:P.slate)))),
    ]);
  });
}
