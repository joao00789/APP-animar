import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'app_scope.dart';
import 'app_theme.dart';
import 'theme.dart';

void showThemePanel(BuildContext context) {
  showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const _ThemePanel());
}

class _ThemePanel extends StatelessWidget {
  const _ThemePanel();
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return AnimatedBuilder(animation: st, builder: (_, __) {
      Widget chip(AppThemeSpec s, bool sel) => Padding(
        padding: const EdgeInsets.only(right:8, bottom:8),
        child: ChoiceChip(
          label: Text(s.name),
          selected: sel,
          selectedColor: P.violet,
          avatar: CircleAvatar(backgroundColor: Color(s.surface)),
          onSelected: (_) => st.apply(s),
        ),
      );
      return Padding(
        padding: EdgeInsets.fromLTRB(16,16,16,16+MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          const Text('Temas', style: TextStyle(fontSize:18, fontWeight: FontWeight.w600)),
          const SizedBox(height:10),
          Wrap(children:[for(final s in st.presets) chip(s, st.current.id==s.id)]),
          if (st.custom.isNotEmpty) ...[const SizedBox(height:8), const Text('Personalizados', style: TextStyle(color:P.slate)), Wrap(children:[for(final s in st.custom) chip(s, st.current.id==s.id)])],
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
        TextField(decoration: const InputDecoration(labelText:'Nome'), controller: TextEditingController(text:s.name), onChanged:(v)=>s.name=v),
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
