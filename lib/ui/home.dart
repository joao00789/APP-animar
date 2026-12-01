import 'dart:io';
import 'package:flutter/material.dart';
import '../core/engine/document.dart';
import '../core/project/project_store.dart';
import 'editor.dart';
import 'theme_panel.dart';
import 'theme.dart';

class _ProjectResolution {
  final String quality;
  final int width;
  final int height;

  const _ProjectResolution(this.quality, this.width, this.height);

  String get label => '$quality · $width × $height';
}

class _AspectPreset {
  final String label;
  final double ratio;
  final List<_ProjectResolution> resolutions;
  final int defaultIndex;

  const _AspectPreset(
    this.label,
    this.ratio,
    this.resolutions, {
    this.defaultIndex = 0,
  });
}

class _ProjectSetup {
  final String name;
  final int width;
  final int height;
  final int fps;

  const _ProjectSetup(this.name, this.width, this.height, this.fps);
}

const _aspectPresets = [
  _AspectPreset('16:9', 16 / 9, [
    _ProjectResolution('1080p', 1920, 1080),
    _ProjectResolution('720p', 1280, 720),
    _ProjectResolution('480p', 854, 480),
  ], defaultIndex: 1),
  _AspectPreset('1:1', 1, [
    _ProjectResolution('2K', 2048, 2048),
    _ProjectResolution('1080p', 1080, 1080),
    _ProjectResolution('720p', 720, 720),
  ], defaultIndex: 1),
  _AspectPreset('9:16', 9 / 16, [
    _ProjectResolution('1080p', 1080, 1920),
    _ProjectResolution('720p', 720, 1280),
    _ProjectResolution('480p', 480, 854),
  ], defaultIndex: 1),
  _AspectPreset('4:3', 4 / 3, [
    _ProjectResolution('1600', 1600, 1200),
    _ProjectResolution('1080p', 1440, 1080),
    _ProjectResolution('720p', 960, 720),
  ], defaultIndex: 1),
  _AspectPreset('4:5', 4 / 5, [
    _ProjectResolution('Story', 1080, 1350),
    _ProjectResolution('720p', 720, 900),
  ]),
  _AspectPreset('5:8', 5 / 8, [
    _ProjectResolution('Tablet', 1600, 2560),
    _ProjectResolution('720p', 800, 1280),
  ]),
  _AspectPreset('A4', 2480 / 3508, [
    _ProjectResolution('A4', 2480, 3508),
    _ProjectResolution('A4 compacto', 1240, 1754),
  ]),
];

class _NewProjectDialog extends StatefulWidget {
  const _NewProjectDialog();

  @override
  State<_NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends State<_NewProjectDialog> {
  final _nameController = TextEditingController(text: 'Novo projeto');
  final _widthController = TextEditingController(text: '1280');
  final _heightController = TextEditingController(text: '720');
  final _fpsController = TextEditingController(text: '8');
  _AspectPreset _aspect = _aspectPresets.first;
  late _ProjectResolution _resolution =
      _aspect.resolutions[_aspect.defaultIndex];
  bool _customDimensions = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _fpsController.dispose();
    super.dispose();
  }

  double get _previewRatio {
    if (_customDimensions) {
      final width = int.tryParse(_widthController.text);
      final height = int.tryParse(_heightController.text);
      if (width != null && height != null && width > 0 && height > 0) {
        return width / height;
      }
    }
    return _aspect.ratio;
  }

  int get _width =>
      _customDimensions ? int.tryParse(_widthController.text) ?? 0 : _resolution.width;
  int get _height =>
      _customDimensions ? int.tryParse(_heightController.text) ?? 0 : _resolution.height;

  void _selectAspect(_AspectPreset preset) {
    setState(() {
      _aspect = preset;
      _customDimensions = false;
      _resolution = preset.resolutions[preset.defaultIndex];
      _widthController.text = '${_resolution.width}';
      _heightController.text = '${_resolution.height}';
      _error = null;
    });
  }

  void _create() {
    final width = _width;
    final height = _height;
    final fps = int.tryParse(_fpsController.text);
    if (width < 64 || width > 4096 || height < 64 || height > 4096) {
      setState(() => _error = 'Use dimensões entre 64 e 4096 px.');
      return;
    }
    if (fps == null || fps < 1 || fps > 30) {
      setState(() => _error = 'A taxa de quadros deve ficar entre 1 e 30 FPS.');
      return;
    }
    Navigator.pop(
      context,
      _ProjectSetup(
        _nameController.text.trim().isEmpty
            ? 'Sem título'
            : _nameController.text.trim(),
        width,
        height,
        fps,
      ),
    );
  }

  Widget _preview() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Proporção do quadro',
              style: TextStyle(color: P.slate, fontSize: 12)),
          const SizedBox(height: 8),
          Container(
            height: 146,
            width: double.infinity,
            decoration: BoxDecoration(
              color: P.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: P.slate.withOpacity(.2)),
            ),
            child: Center(
              child: AspectRatio(
                aspectRatio: _previewRatio.clamp(.25, 4).toDouble(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: P.graphite,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: P.slate.withOpacity(.4)),
                  ),
                  child: Center(
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: P.text.withOpacity(.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.play_arrow, color: P.text, size: 30),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            '${_customDimensions ? 'Personalizado' : _aspect.label} · $_width × $_height px',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final preset in _aspectPresets)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(preset.label),
                      selected: !_customDimensions && _aspect == preset,
                      selectedColor: P.violet.withOpacity(.25),
                      onSelected: (_) => _selectAspect(preset),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );

  Widget _settings() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nome do projeto',
              prefixIcon: Icon(Icons.drive_file_rename_outline),
            ),
          ),
          const SizedBox(height: 12),
          if (!_customDimensions)
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Resolução',
                prefixIcon: Icon(Icons.high_quality),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<_ProjectResolution>(
                  value: _resolution,
                  isExpanded: true,
                  items: [
                    for (final resolution in _aspect.resolutions)
                      DropdownMenuItem(
                        value: resolution,
                        child: Text(resolution.label,
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (resolution) {
                    if (resolution == null) return;
                    setState(() {
                      _resolution = resolution;
                      _widthController.text = '${resolution.width}';
                      _heightController.text = '${resolution.height}';
                    });
                  },
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _widthController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Largura'),
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _heightController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Altura'),
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
              ],
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _customDimensions = !_customDimensions;
                _error = null;
              }),
              icon: Icon(
                  _customDimensions ? Icons.tune : Icons.aspect_ratio),
              label: Text(_customDimensions
                  ? 'Usar resoluções prontas'
                  : 'Dimensões personalizadas'),
            ),
          ),
          TextField(
            controller: _fpsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Quadros por segundo (FPS)',
              prefixIcon: Icon(Icons.speed),
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
    return Dialog(
      backgroundColor: P.graphite,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 740,
          maxHeight: MediaQuery.sizeOf(context).height * .92,
        ),
        child: SizedBox(
          width: 740,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Criar projeto',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w700)),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: isLandscape
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: SingleChildScrollView(
                                child: _preview(),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              flex: 6,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _settings(),
                              ),
                            ),
                          ],
                        )
                      : SingleChildScrollView(
                          child: Column(
                            children: [
                              _preview(),
                              const SizedBox(height: 14),
                              _settings(),
                            ],
                          ),
                        ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _error!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _create,
                    child: const Text('Criar projeto'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
    final setup = await showDialog<_ProjectSetup>(
      context: context,
      builder: (_) => const _NewProjectDialog(),
    );
    if (setup == null || !mounted) return;
    final d = Document(setup.width, setup.height, name: setup.name)
      ..fps = setup.fps
      ..folder = folder;
    await ProjectStore.save(d);
    _open(d);
  }

  void _menu(ProjectInfo p) => showAppBottomSheet(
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
