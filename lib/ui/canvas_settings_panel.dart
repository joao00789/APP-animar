import 'package:flutter/material.dart';
import '../core/engine/document.dart';
import 'studio_slider.dart';
import 'theme.dart';

void showCanvasSettings(BuildContext context, Document doc) {
  showModalBottomSheet(context: context, builder: (_) => _Sheet(doc: doc));
}

class _Sheet extends StatefulWidget {
  final Document doc; const _Sheet({required this.doc});
  @override State<_Sheet> createState()=>_SheetState();
}

class _SheetState extends State<_Sheet> {
  Document get d => widget.doc;
  @override Widget build(BuildContext context) {
    final tex = ['plain','dots','grid','lines','kraft','cold'];
    final names = {'plain':'Liso','dots':'Pontilhado','grid':'Quadriculado','lines':'Pautado','kraft':'Kraft','cold':'Frio'};
    final tints = [0xFFFFFFFF,0xFFF5F0E6,0xFFECECEC,0xFFE8F0F8,0xFFF2E6D8];
    return Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children:[
      const Text('Folha de desenho', style: TextStyle(fontSize:18,fontWeight:FontWeight.w600)),
      const SizedBox(height:8),
      const Text('Textura'),
      Wrap(spacing:8, children:[for(final t in tex) ChoiceChip(label: Text(names[t]!), selected:d.paperTex==t, selectedColor:P.violet, onSelected:(_){ setState(()=>d.paperTex=t); d.changed(); })]),
      const SizedBox(height:8),
      const Text('Cor do papel'),
      Wrap(spacing:8, children:[for(final c in tints) GestureDetector(onTap:(){ setState(()=>d.paperTint=c); d.changed(); }, child: Container(width:34,height:34, decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle, border: Border.all(color:d.paperTint==c?P.accent:P.slate, width:2))))]),
      StudioSlider(
        label: 'Intensidade do papel',
        value: d.paperIntensity,
        min: 0,
        max: .5,
        icon: Icons.texture,
        onChanged: (v) { setState(()=>d.paperIntensity=v); d.changed(); },
      ),
    ]));
  }
}
