import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../core/engine/document.dart';
import '../core/export/exporter.dart';
import 'theme.dart';

void showExportPanel(BuildContext context, Document d) => showAppBottomSheet(
    context: context, isScrollControlled: true, builder: (_) => _Export(d));

class _Export extends StatefulWidget {
  final Document d;
  const _Export(this.d);
  @override
  State<_Export> createState() => _ExportState();
}

class _ExportState extends State<_Export> {
  final o = ExportOpts();
  final prog = ValueNotifier<double>(0);
  bool busy = false;
  String msg = '';
  static const names = {Fmt.gif: 'GIF', Fmt.mp4: 'MP4', Fmt.pngSeq: 'PNG (sequência)', Fmt.pngFrame: 'PNG (quadro atual)'};

  Future<void> _go() async {
    setState(() { busy = true; msg = 'Exportando…'; prog.value = 0; });
    try {
      final files = await Exporter.run(widget.d, o, prog);
      setState(() { busy = false; msg = 'Concluído: ${files.length} arquivo(s)'; });
      await Share.shareXFiles([for (final f in files) XFile(f)]);
    } catch (e) {
      setState(() { busy = false; msg = 'Erro: $e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final w = (d.w * o.scale).round(), h = (d.h * o.scale).round();
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Exportar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final e in names.entries)
            ChoiceChip(label: Text(e.value), selected: o.fmt == e.key, selectedColor: P.violet, onSelected: busy ? null : (_) => setState(() => o.fmt = e.key)),
        ]),
        Row(children: [
          SizedBox(width: 120, child: Text('Resolução $w×$h', style: const TextStyle(fontSize: 13))),
          Expanded(child: Slider(value: o.scale, min: .25, max: 1, divisions: 15, label: '${(o.scale * 100).round()}%', onChanged: busy ? null : (v) => setState(() => o.scale = v))),
        ]),
        if (o.fmt == Fmt.mp4)
          Row(children: [
            const SizedBox(width: 120, child: Text('Qualidade', style: TextStyle(fontSize: 13))),
            Expanded(child: Slider(value: o.quality, min: .2, max: 1, label: '${(o.quality * 100).round()}%', onChanged: busy ? null : (v) => setState(() => o.quality = v))),
          ]),
        if (o.fmt != Fmt.mp4)
          SwitchListTile(dense: true, title: const Text('Fundo transparente'), value: o.transparent, onChanged: busy ? null : (v) => setState(() => o.transparent = v)),
        if (o.fmt == Fmt.gif)
          SwitchListTile(dense: true, title: Text('Repetir em loop'), value: o.loop, onChanged: busy ? null : (v) => setState(() => o.loop = v)),
        ValueListenableBuilder<double>(valueListenable: prog, builder: (_, v, __) => busy ? LinearProgressIndicator(value: v) : const SizedBox(height: 4)),
        const SizedBox(height: 6),
        Text(msg, style: TextStyle(color: P.slate)),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: P.violet), onPressed: busy ? null : _go, child: const Text('Exportar e compartilhar'))),
      ]),
    );
  }
}
