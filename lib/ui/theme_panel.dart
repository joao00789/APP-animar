import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'app_scope.dart';
import 'app_theme.dart';
import 'theme.dart';

void showThemePanel(BuildContext context) {
  showAppBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ThemePanel(),
  );
}

class _ThemePanel extends StatelessWidget {
  const _ThemePanel();

  Widget _themeCard(AppThemeState state, AppThemeSpec spec) {
    final selected = state.current.id == spec.id;
    return Material(
      color: P.graphite,
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => state.apply(spec),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Color(spec.bg),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: P.slate.withOpacity(.25)),
                  ),
                  padding: const EdgeInsets.all(7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Color(spec.surface),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 23,
                        decoration: BoxDecoration(
                          color: Color(spec.accent),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 23,
                        decoration: BoxDecoration(
                          color: Color(spec.text),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      spec.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle, size: 17, color: P.violet),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeGrid(AppThemeState state, List<AppThemeSpec> specs) {
    if (specs.isEmpty) return const SizedBox.shrink();
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: [
        for (final spec in specs) _themeCard(state, spec),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return AnimatedBuilder(
      animation: st,
      builder: (_, __) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          12 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .82,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: P.slate.withOpacity(.55),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Escolher tema',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Temas do aplicativo',
                          style: TextStyle(color: P.slate, fontSize: 12)),
                      const SizedBox(height: 8),
                      _themeGrid(st, st.presets),
                      if (st.custom.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text('Personalizados',
                            style: TextStyle(
                                color: P.slate,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        _themeGrid(st, st.custom),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _edit(context, st),
                  icon: const Icon(Icons.tune),
                  label: const Text('Criar tema personalizado'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, AppThemeState st) async {
    final s = st.current.copy()..id='c${DateTime.now().microsecondsSinceEpoch}'..name='Meu tema';
    await showDialog(context: context, builder: (_) => _ThemeEditor(st: st, spec: s));
  }
}

class _ThemeEditor extends StatefulWidget {
  final AppThemeState st; final AppThemeSpec spec;
  const _ThemeEditor({required this.st, required this.spec});
  @override State<_ThemeEditor> createState()=>_ThemeEditorState();
}
class _ThemeEditorState extends State<_ThemeEditor> {
  late AppThemeSpec s = widget.spec;
  late final TextEditingController _nameController =
      TextEditingController(text: s.name);

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Widget colorRow(String label, int value, ValueChanged<int> on) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    trailing: GestureDetector(onTap: () async {
      Color cur = Color(value);
      final result = await showDialog<Color>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setPickerState) => AlertDialog(
            title: Text(label),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ColorPicker(
                    pickerColor: cur,
                    onColorChanged: (c) => setPickerState(() => cur = c),
                    enableAlpha: false,
                    hexInputBar: true,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Cores rápidas',
                        style: TextStyle(color: P.slate, fontSize: 12)),
                  ),
                  Wrap(
                    spacing: 10,
                    children: [
                      for (final swatch in [
                        Colors.black,
                        Colors.white,
                        const Color(0xFF808080),
                      ])
                        IconButton(
                          tooltip: swatch == Colors.black
                              ? 'Preto'
                              : swatch == Colors.white
                                  ? 'Branco'
                                  : 'Cinza',
                          onPressed: () =>
                              setPickerState(() => cur = swatch),
                          icon: CircleAvatar(
                            backgroundColor: swatch,
                            radius: 14,
                            child: cur.value == swatch.value
                                ? Icon(
                                    Icons.check,
                                    size: 16,
                                    color: swatch == Colors.white
                                        ? Colors.black
                                        : Colors.white,
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar')),
              FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, cur),
                  child: const Text('Aplicar')),
            ],
          ),
        ),
      );
      if (result != null) setState(() => on(result.value));
    }, child: CircleAvatar(backgroundColor: Color(value))),
  );
  @override Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Personalizar tema'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children:[
        TextField(decoration: const InputDecoration(labelText:'Nome'), controller: _nameController, onChanged:(v)=>s.name=v),
        colorRow('Fundo', s.bg, (v)=>s.bg=v),
        colorRow('Superfície', s.surface, (v)=>s.surface=v),
        colorRow('Destaque', s.accent, (v)=>s.accent=v),
        colorRow('Texto', s.text, (v)=>s.text=v),
        SwitchListTile(title: const Text('Fundo gradiente'), value: s.gradient, onChanged:(v)=>setState(()=>s.gradient=v)),
        if (s.gradient) colorRow('Gradiente A', s.gradA, (v)=>s.gradA=v),
        if (s.gradient) colorRow('Gradiente B', s.gradB, (v)=>s.gradB=v),
      ])),
      actions: [
        TextButton(onPressed: ()=>Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: (){ widget.st.addCustom(s); widget.st.apply(s); Navigator.pop(context); }, child: const Text('Salvar')),
      ],
    );
  }
}
