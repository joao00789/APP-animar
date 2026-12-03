import 'dart:io';
import 'dart:math' as math;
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
    var previewPlaying = false;
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => StatefulBuilder(builder: (_, setPreview) => AlertDialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              contentPadding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              title: Text('Novo projeto'),
              content: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(controller: nc, decoration: const InputDecoration(labelText: 'Nome')),
                  const SizedBox(height: 10),
                  _resolutionPreview(
                    width: int.tryParse(wc.text) ?? 1080,
                    height: int.tryParse(hc.text) ?? 1080,
                    playing: previewPlaying,
                    onToggle: () => setPreview(
                        () => previewPlaying = !previewPlaying),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: Text('TAMANHOS PREDEFINIDOS', style: TextStyle(color:P.slate, fontSize:11, fontWeight:FontWeight.w700, letterSpacing:.7))),
                    Text('${presets.length} opções', style: TextStyle(color:P.slate, fontSize:11)),
                  ]),
                  const SizedBox(height: 8),
                  SizedBox(height: 74, child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: presets.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final p = presets[i];
                      final selected = wc.text == '${p.$2}' && hc.text == '${p.$3}';
                      final root = math.sqrt(p.$2 / p.$3).clamp(.65, 1.25).toDouble();
                      return Material(color: selected ? P.violet.withOpacity(.25) : P.bg, borderRadius: BorderRadius.circular(12), child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setPreview(() { wc.text = '${p.$2}'; hc.text = '${p.$3}'; }),
                        child: AnimatedContainer(duration: const Duration(milliseconds: 200), width: 132, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: selected ? P.accent : P.slate.withOpacity(.24), width: selected ? 1.5 : 1)),
                          child: Row(children: [
                            AnimatedContainer(duration: const Duration(milliseconds: 220), width: 22.0 * root, height: 22.0 / root, decoration: BoxDecoration(color: const Color(0xFFF2F0EC), borderRadius: BorderRadius.circular(3), border: Border.all(color: selected ? P.accent : P.slate.withOpacity(.55)))),
                            const SizedBox(width: 9),
                            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color:P.text, fontSize:12, fontWeight:FontWeight.w600)), const SizedBox(height:3), Text('${p.$2}×${p.$3}', maxLines:1, overflow:TextOverflow.ellipsis, style: TextStyle(color:P.slate, fontSize:10))])),
                            if (selected) Icon(Icons.check_circle, color:P.accent, size:15),
                          ]),
                        ),
                      ));
                    },
                  )),
                  const SizedBox(height:8),
                  Row(children: [
                    Expanded(child: TextField(controller: wc, keyboardType: TextInputType.number, onChanged: (_) => setPreview(() {}), decoration: const InputDecoration(labelText: 'Largura'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: hc, keyboardType: TextInputType.number, onChanged: (_) => setPreview(() {}), decoration: const InputDecoration(labelText: 'Altura'))),
                  ]),
                  TextField(controller: fc, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quadros por segundo (FPS)', prefixIcon: Icon(Icons.speed))),
                ]),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                FilledButton(style: FilledButton.styleFrom(backgroundColor: P.violet), onPressed: () => Navigator.pop(context, true), child: const Text('Criar')),
              ],
            )));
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

  Widget _resolutionPreview({
    required int width,
    required int height,
    required bool playing,
    required VoidCallback onToggle,
  }) =>
      SizedBox(
          height: 142,
          child: LayoutBuilder(builder: (context, constraints) {
            final safeWidth = width.clamp(64, 4096);
            final safeHeight = height.clamp(64, 4096);
            final ratio = (safeWidth / safeHeight).clamp(.35, 2.4).toDouble();
            final canvasHeight =
                math.min(98.0, constraints.maxHeight - 28).toDouble();
            final canvasWidth =
                math.min(constraints.maxWidth * .72, canvasHeight * ratio)
                    .toDouble();
            return Stack(alignment: Alignment.center, children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: P.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: P.slate.withOpacity(.25)),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeInOutCubic,
                width: canvasWidth,
                height: canvasHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F0EC),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: P.accent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _PreviewGridPainter()),
                  ),
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeInOut,
                    alignment: playing
                        ? const Alignment(.45, -.25)
                        : const Alignment(-.45, .25),
                    child: Container(
                      width: math.max(7.0, canvasWidth * .08).toDouble(),
                      height: math.max(7.0, canvasWidth * .08).toDouble(),
                      decoration: BoxDecoration(
                        color: P.accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: P.accent.withOpacity(.45),
                            blurRadius: playing ? 10 : 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ]),
              ),
              Positioned(
                left: 10,
                top: 8,
                child: Text(
                  '${safeWidth}×$safeHeight px',
                  style: TextStyle(color: P.text, fontSize: 11),
                ),
              ),
              Positioned(
                right: 6,
                bottom: 3,
                child: IconButton(
                  tooltip: playing ? 'Pausar prévia' : 'Reproduzir prévia',
                  onPressed: onToggle,
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      playing ? Icons.pause_circle : Icons.play_circle,
                      key: ValueKey(playing),
                      color: P.accent,
                      size: 27,
                    ),
                  ),
                ),
              ),
            ]);
          }),
        );

  @override
  Widget build(BuildContext context) {
    final folders = {for (final i in items) if (i.folder.isNotEmpty) i.folder};
    final shown = items.where((i) => folder.isEmpty || i.folder == folder).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(backgroundColor: P.violet, onPressed: _new, icon: const Icon(Icons.add), label: Text('Novo')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children:[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset('assets/logo.jpeg', width: 52, height: 52, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Text('Studio Anim', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700))),
              IconButton(onPressed: ()=>showThemePanel(context), icon: const Icon(Icons.color_lens_outlined))
            ]),
            const SizedBox(height: 10),
            if (folders.isNotEmpty)
              SizedBox(height: 40, child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final f in ['', ...folders])
                  Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(f.isEmpty ? 'Todos' : f), selected: folder == f, selectedColor: P.violet, onSelected: (_) => setState(() => folder = f))),
              ])),
            Expanded(
              child: shown.isEmpty
                  ? Center(child: Text('Nenhum projeto ainda.\nToque em Novo para começar.', textAlign: TextAlign.center, style: TextStyle(color: P.slate)))
                  : LayoutBuilder(builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 1000
                          ? 4
                          : constraints.maxWidth >= 640
                              ? 3
                              : 2;
                      return GridView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 80),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: constraints.maxWidth >= 640 ? 1.15 : .85,
                        ),
                        itemCount: shown.length,
                        itemBuilder: (_, i) {
                          final p = shown[i];
                          return TweenAnimationBuilder<double>(
                            tween: Tween(begin:.96,end:1), duration: Duration(milliseconds: 220 + i*30),
                            builder: (_,v,ch)=>Transform.scale(scale:v, child: Opacity(opacity:v, child: ch)),
                            child: GestureDetector(
                              onTap: () async { final d = await ProjectStore.load(p.id); if (d != null && mounted) _open(d); },
                              onLongPress: () => _menu(p),
                              child: Container(
                                decoration: BoxDecoration(color: P.graphite, borderRadius: BorderRadius.circular(14), boxShadow:[BoxShadow(color: Colors.black.withOpacity(.12), blurRadius:8, offset: const Offset(0,3))]),
                                padding: const EdgeInsets.all(8),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Expanded(child: Center(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(p.thumb), fit: BoxFit.contain, errorBuilder: (_, __, ___) => Container(color: Colors.white))))),
                                  const SizedBox(height: 6),
                                  Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  Text('${p.w}×${p.h} · ${_date(p.modified)}', style: TextStyle(fontSize: 11, color: P.slate)),
                                ]),
                              ),
                            ),
                          );
                        },
                      );
                    }),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PreviewGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x16000000)
      ..strokeWidth = 1;
    for (var x = 12.0; x < size.width; x += 16) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 12.0; y < size.height; y += 16) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PreviewGridPainter oldDelegate) => false;
}
