import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'app_scope.dart';
import 'app_theme.dart';
import 'theme.dart';

void showThemePanel(BuildContext context) {
  showModalBottomSheet(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _ThemePanel());
}

class _ThemePanel extends StatelessWidget {
  const _ThemePanel();
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return AnimatedBuilder(animation: st, builder: (_, __) {
      Widget card(AppThemeSpec s, double width) {
        final selected = st.current.id == s.id;
        return GestureDetector(
          onTap: () => st.apply(s),
          child: AnimatedContainer(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
            width: width,
            height: 88,
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Color(s.surface),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? Color(s.accent) : Color(s.text).withOpacity(.12),
                width: selected ? 2 : 1,
              ),
              boxShadow: selected
                  ? [BoxShadow(color: Color(s.accent).withOpacity(.14), blurRadius: 12)]
                  : null,
            ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: s.gradient ? null : Color(s.bg),
                          gradient: s.gradient
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(s.gradA), Color(s.gradB)],
                                )
                              : null,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        padding: const EdgeInsets.all(5),
                        child: Row(children: [
                          Container(
                            width: 13,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Color(s.accent),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Color(s.text).withOpacity(.8),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  height: 4,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Color(s.text).withOpacity(.24),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(width: 7),
                    CircleAvatar(radius: 9, backgroundColor: Color(s.accent)),
                  ]),
                ),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(s.text),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle, color: Color(s.accent), size: 15),
                ]),
              ],
            ),
          ),
        );
      }

      return Padding(
        padding: EdgeInsets.fromLTRB(16,16,16,16+MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Aparência do estúdio', style: TextStyle(fontSize:18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('Personalize as cores e a orientação do espaço', style: TextStyle(fontSize: 12, color: P.slate)),
            ])),
            IconButton(tooltip: 'Fechar', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height:12),
          Text('Orientação do app', style: TextStyle(color:P.slate, fontWeight:FontWeight.w600)),
          const SizedBox(height:6),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'portrait',
                icon: Icon(Icons.stay_current_portrait),
                label: Text('Vertical'),
              ),
              ButtonSegment(
                value: 'landscape',
                icon: Icon(Icons.stay_current_landscape),
                label: Text('Horizontal'),
              ),
            ],
            selected: {st.orientation},
            onSelectionChanged: (value) async {
              final orientation = value.first;
              st.setOrientation(orientation);
              await SystemChrome.setPreferredOrientations(
                orientation == 'landscape'
                    ? const [
                        DeviceOrientation.landscapeLeft,
                        DeviceOrientation.landscapeRight,
                      ]
                    : const [DeviceOrientation.portraitUp],
              );
            },
          ),
          const SizedBox(height:16),
          Text('Paletas do estúdio', style: TextStyle(color:P.slate, fontWeight:FontWeight.w600)),
          const SizedBox(height:8),
          LayoutBuilder(builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - 9) / 2;
            return Wrap(spacing: 9, runSpacing: 0, children:[for(final s in st.presets) card(s, cardWidth)]);
          }),
          if (st.custom.isNotEmpty) ...[const SizedBox(height:4), Text('Meus temas', style: TextStyle(color:P.slate, fontWeight:FontWeight.w600)), const SizedBox(height:8), LayoutBuilder(builder: (context, constraints) { final cardWidth = (constraints.maxWidth - 9) / 2; return Wrap(spacing:9, children:[for(final s in st.custom) card(s, cardWidth)]); })],
          const SizedBox(height:12),
          FilledButton.icon(style: FilledButton.styleFrom(backgroundColor:P.violet), onPressed: ()=>_edit(context, st), icon: const Icon(Icons.tune), label: const Text('Personalizar tema')),
        ])),
      );
    });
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
      await showDialog(context: context, builder: (_)=>AlertDialog(content: SingleChildScrollView(child: ColorPicker(pickerColor: cur, onColorChanged:(c)=>cur=c, enableAlpha:false, hexInputBar:true)), actions:[TextButton(onPressed: ()=>Navigator.pop(context), child: const Text('OK'))]));
      setState(()=>on(cur.value));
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
