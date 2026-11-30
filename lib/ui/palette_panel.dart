import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../core/brush/tool_state.dart';
import '../core/color/harmony.dart';
import '../core/palette/palette_state.dart';
import 'theme.dart';

void showPalettePanel(BuildContext c, ToolState t, PaletteState p) =>
    showModalBottomSheet(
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

  void _menu(int i) => showModalBottomSheet(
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
                leading: const Icon(Icons.arrow_back),
                title: const Text('Mover para trás'),
                onTap: () { p.move(i, -1); Navigator.pop(context); }),
            ListTile(
                leading: const Icon(Icons.arrow_forward),
                title: const Text('Mover para frente'),
                onTap: () { p.move(i, 1); Navigator.pop(context); }),
            ListTile(
                leading: const Icon(Icons.copy),
                title: Text('Copiar ${hex(Color(p.cur.colors[i]))}'),
                onTap: () { Clipboard.setData(ClipboardData(text: hex(Color(p.cur.colors[i])))); Navigator.pop(context); }),
            ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remover'),
                onTap: () { p.removeAt(i); Navigator.pop(context); }),
          ]));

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
              SizedBox(
                height: 40,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (var i = 0; i < p.list.length; i++)
                    Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                            avatar: CircleAvatar(backgroundColor: Color(p.list[i].tint), radius: 6),
                            label: Text(p.list[i].name),
                            selected: p.sel == i,
                            selectedColor: P.violet,
                            onSelected: (_) { p.sel = i; p.notifyListeners(); })),
                  ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: const Text('Nova'),
                      onPressed: () async {
                        final n = await _ask('Nome da paleta', 'Nova paleta');
                        if (n != null && n.isNotEmpty) p.create(n);
                      }),
                ]),
              ),
              Row(children: [
                IconButton(tooltip: 'Adicionar cor atual', icon: const Icon(Icons.add_circle_outline), onPressed: () => p.addColor(t.color)),
                IconButton(
                    tooltip: 'Renomear',
                    icon: const Icon(Icons.drive_file_rename_outline),
                    onPressed: () async {
                      final n = await _ask('Renomear', p.cur.name);
                      if (n != null && n.isNotEmpty) p.rename(n);
                    }),
                IconButton(tooltip: 'Duplicar', icon: const Icon(Icons.copy_all_outlined), onPressed: p.duplicate),
                IconButton(
                    tooltip: 'Cor da paleta',
                    icon: Icon(Icons.circle, color: Color(p.cur.tint)),
                    onPressed: () async {
                      final c = await _pick(Color(p.cur.tint));
                      if (c != null) p.setTint(c);
                    }),
                IconButton(tooltip: 'Excluir', icon: const Icon(Icons.delete_outline), onPressed: p.delete),
                const Spacer(),
                IconButton(
                    tooltip: 'Copiar paleta (JSON)',
                    icon: const Icon(Icons.upload_outlined),
                    onPressed: () => Clipboard.setData(ClipboardData(text: p.export()))),
                IconButton(
                    tooltip: 'Colar paleta (JSON)',
                    icon: const Icon(Icons.download_outlined),
                    onPressed: () async {
                      final d = await Clipboard.getData('text/plain');
                      if (d?.text != null) p.import(d!.text!);
                    }),
                IconButton(
                    tooltip: grid ? 'Lista' : 'Grade',
                    icon: Icon(grid ? Icons.view_list : Icons.grid_view),
                    onPressed: () => setState(() => grid = !grid)),
              ]),
              if (cs.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Paleta vazia. Toque em + para adicionar a cor atual.', style: TextStyle(color: P.slate))),
              if (grid)
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < cs.length; i++) _sw(Color(cs[i]), () => t.set(() => t.color = Color(cs[i])), () => _menu(i)),
                ])
              else
                for (var i = 0; i < cs.length; i++)
                  ListTile(
                    dense: true,
                    leading: _sw(Color(cs[i]), () => t.set(() => t.color = Color(cs[i]))),
                    title: Text(hex(Color(cs[i]))),
                    onTap: () => t.set(() => t.color = Color(cs[i])),
                    trailing: IconButton(icon: const Icon(Icons.more_vert), onPressed: () => _menu(i)),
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
            ]),
          );
        },
      );
}
