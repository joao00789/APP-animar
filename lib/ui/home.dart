import 'package:flutter/material.dart';
import 'editor.dart';
import 'theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const presets = [
    ('Quadrado 1080', 1080, 1080),
    ('Paisagem 1280×720', 1280, 720),
    ('Retrato 720×1280', 720, 1280),
    ('Alta 2048', 2048, 2048),
  ];

  Future<void> _new(BuildContext context) async {
    final wc = TextEditingController(text: '1080'),
        hc = TextEditingController(text: '1080');
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Novo desenho'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(spacing: 8, children: [
            for (final p in presets)
              ActionChip(
                  label: Text(p.$1),
                  onPressed: () {
                    wc.text = '${p.$2}';
                    hc.text = '${p.$3}';
                  }),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: TextField(
                    controller: wc,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Largura'))),
            const SizedBox(width: 12),
            Expanded(
                child: TextField(
                    controller: hc,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Altura'))),
          ]),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: P.violet),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Criar')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final w = (int.tryParse(wc.text) ?? 1080).clamp(64, 4096);
    final h = (int.tryParse(hc.text) ?? 1080).clamp(64, 4096);
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => EditorScreen(w: w, h: h)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 24),
              const Text('Studio Anim',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Desenho e animação 2D',
                  style: TextStyle(color: P.slate)),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: P.violet,
                      padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: () => _new(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Novo desenho'),
                ),
              ),
            ]),
          ),
        ),
      );
}
