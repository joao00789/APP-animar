import 'dart:io';
import 'package:flutter/material.dart';
import '../core/engine/document.dart';
import '../core/project/project_store.dart';
import 'editor.dart';
import 'theme_panel.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  List<ProjectInfo> items = [];
  String folder = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await ProjectStore.list();
    if (mounted) setState(() => items = l);
  }

  Future<void> _open(Document d) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditorScreen(doc: d)));
    _load();
  }

  Future<String?> _ask(String t, String init) {
    final c = TextEditingController(text: init);
    return showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(title: Text(t), content: TextField(controller: c, autofocus: true), actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('OK')),
            ]));
  }

  Future<void> _new() async {
    final nc = TextEditingController(text: 'Novo projeto'),
        wc = TextEditingController(text: '1080'),
        hc = TextEditingController(text: '1080'),
        fc = TextEditingController(text: '8');
    const presets = [
      ('Quadrado', 1080, 1080), ('Retrato', 1080, 1920), ('Paisagem', 1920, 1080),
      ('Story', 1080, 1350), ('4K Quadrado', 2048, 2048), ('A4 Retrato', 2480, 3508),
      ('Tela HD', 1280, 720), ('Tablet', 1600, 2560),
    ];
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
              title: Text('Novo projeto'),
              content: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(controller: nc, decoration: const InputDecoration(labelText: 'Nome')),
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerLeft, child: Text('Presets de dimensão', style: TextStyle(color:P.slate))),
                  const SizedBox(height:6),
                  Wrap(spacing: 6, runSpacing:6, children: [
                    for (final p in presets) ActionChip(label: Text('${p.$1} ${p.$2}×${p.$3}'), onPressed: () { wc.text = '${p.$2}'; hc.text = '${p.$3}'; }),
                  ]),
                  const SizedBox(height:8),
                  Row(children: [
                    Expanded(child: TextField(controller: wc, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Largura'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: hc, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Altura'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: fc, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'FPS'))),
                  ]),
                ]),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                FilledButton(style: FilledButton.styleFrom(backgroundColor: P.violet), onPressed: () => Navigator.pop(context, true), child: const Text('Criar')),
              ],
            ));
    if (ok != true || !mounted) return;
    final d = Document((int.tryParse(wc.text) ?? 1080).clamp(64, 4096), (int.tryParse(hc.text) ?? 1080).clamp(64, 4096),
        name: nc.text.trim().isEmpty ? 'Sem título' : nc.text.trim())
      ..fps = (int.tryParse(fc.text) ?? 8).clamp(1, 30)
      ..folder = folder;
    await ProjectStore.save(d);
    _open(d);
  }

  void _menu(ProjectInfo p) => showModalBottomSheet(
      context: context,
      builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Renomear'), onTap: () async {
              Navigator.pop(context);
              final n = await _ask('Renomear', p.name);
              if (n != null && n.isNotEmpty) { await ProjectStore.rename(p.id, n); _load(); }
            }),
            ListTile(leading: const Icon(Icons.folder_outlined), title: const Text('Mover para pasta'), onTap: () async {
              Navigator.pop(context);
              final n = await _ask('Nome da pasta (vazio = nenhuma)', p.folder);
              if (n != null) { await ProjectStore.setFolder(p.id, n); _load(); }
            }),
            ListTile(leading: const Icon(Icons.copy), title: const Text('Duplicar'), onTap: () async { Navigator.pop(context); await ProjectStore.duplicate(p.id); _load(); }),
            ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Excluir'), onTap: () async { Navigator.pop(context); await ProjectStore.delete(p.id); _load(); }),
          ]));

  String _date(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String t(int n) => n.toString().padLeft(2, '0');
    return '${t(d.day)}/${t(d.month)} ${t(d.hour)}:${t(d.minute)}';
  }

  Widget _projectCard(ProjectInfo p) => Material(
        color: P.graphite,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            final d = await ProjectStore.load(p.id);
            if (d != null && mounted) _open(d);
          },
          onLongPress: () => _menu(p),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F0EE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(
                          File(p.thumb),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.brush,
                            size: 38,
                            color: P.slate,
                          ),
                        ),
                        Positioned(
                          left: 8,
                          top: 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(.58),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 4),
                              child: Text(
                                '${p.w} × ${p.h}',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _date(p.modified),
                            style: TextStyle(fontSize: 11, color: P.slate),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Opções do projeto',
                      onPressed: () => _menu(p),
                      icon: const Icon(Icons.more_horiz),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

  Widget _emptyState() => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: P.violet.withOpacity(.13),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.brush, size: 48, color: P.violet),
              ),
              const SizedBox(height: 22),
              const Text(
                'Seu próximo desenho começa aqui',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Crie um projeto para desenhar, animar quadro a quadro e dar vida às suas ideias.',
                textAlign: TextAlign.center,
                style: TextStyle(color: P.slate, height: 1.45),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: P.violet,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                ),
                onPressed: _new,
                icon: const Icon(Icons.add),
                label: const Text('Criar primeiro projeto'),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final folders = {for (final i in items) if (i.folder.isNotEmpty) i.folder};
    final shown = items.where((i) => folder.isEmpty || i.folder == folder).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: P.violet,
        foregroundColor: P.bg,
        elevation: 3,
        onPressed: _new,
        icon: const Icon(Icons.add),
        label: const Text('Novo projeto'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: P.violet.withOpacity(.15),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(Icons.brush, color: P.violet),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Studio Anim',
                            style: TextStyle(
                                fontSize: 21, fontWeight: FontWeight.w700)),
                        SizedBox(height: 2),
                        Text('Desenhe. Anime. Dê vida.',
                            style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Temas do app',
                    onPressed: () => showThemePanel(context),
                    icon: const Icon(Icons.palette_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  const Expanded(
                    child: Text('Seus projetos',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  if (items.isNotEmpty)
                    Text('${shown.length} itens',
                        style: TextStyle(fontSize: 12, color: P.slate)),
                ],
              ),
              if (folders.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final f in ['', ...folders])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(f.isEmpty ? 'Todos' : f),
                            selected: folder == f,
                            selectedColor: P.violet.withOpacity(.24),
                            onSelected: (_) => setState(() => folder = f),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Expanded(
                child: shown.isEmpty
                    ? _emptyState()
                    : GridView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 84),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: .78,
                        ),
                        itemCount: shown.length,
                        itemBuilder: (_, i) => TweenAnimationBuilder<double>(
                          tween: Tween(begin: .96, end: 1),
                          duration: Duration(milliseconds: 180 + i * 25),
                          builder: (_, v, child) => Transform.scale(
                              scale: v,
                              child: Opacity(opacity: v, child: child)),
                          child: _projectCard(shown[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
