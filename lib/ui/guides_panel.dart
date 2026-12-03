import 'package:flutter/material.dart';
import '../core/brush/tool_state.dart';
import '../core/engine/document.dart';
import '../core/engine/symmetry.dart';
import 'studio_slider.dart';
import 'canvas_settings_panel.dart';
import 'theme.dart';

void showGuidesPanel(BuildContext context, ToolState t, Document doc, bool focus, void Function(bool) onFocus) {
  var f = focus;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => StatefulBuilder(
      builder: (_, set) => ListenableBuilder(
        listenable: Listenable.merge([t, doc]),
        builder: (_, __) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Guias, formas e tela', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('Simetria'), 
            Wrap(spacing: 8, children: [
              for (final e in {Sym.off: 'Sem', Sym.v: 'Vertical', Sym.h: 'Horizontal', Sym.both: 'Quadrantes'}.entries)
                ChoiceChip(label: Text(e.value), selected: t.sym == e.key, selectedColor: P.violet, onSelected: (_) => t.set(() => t.sym = e.key)),
            ]),
            const SizedBox(height:8),
            SwitchListTile(
              dense: true,
              title: const Text('Forma rápida ao segurar'),
              subtitle: const Text('Endireita linhas e regulariza ovais após uma pausa'),
              value: t.quickShape,
              onChanged: (v) => t.set(() => t.quickShape = v),
            ),
            const Text('Formas geométricas'),
            Wrap(spacing:8, children:[
              for (final e in {ShapeKind.none:'Livre', ShapeKind.line:'Linha reta', ShapeKind.rect:'Retângulo', ShapeKind.ellipse:'Círculo/Elipse', ShapeKind.triangle:'Triângulo'}.entries)
                ChoiceChip(label: Text(e.value), selected: t.shape==e.key, selectedColor:P.violet, onSelected:(_)=>t.set(()=>t.shape=e.key)),
            ]),
            SwitchListTile(dense: true, title: const Text('Réguas (topo e lateral)'), value: t.rulers, onChanged: (v) => t.set(() => t.rulers = v)),
            SwitchListTile(dense: true, title: Text('Grade/malha (${t.gridSize.round()} px)'), value: t.grid, onChanged: (v) => t.set(() => t.grid = v)),
            if (t.grid)
              StudioSlider(
                label: 'Espaçamento da grade',
                value: t.gridSize,
                min: 16,
                max: 256,
                divisions: 15,
                compact: true,
                icon: Icons.grid_on,
                onChanged: (v) => t.set(() => t.gridSize = v),
              ),
            SwitchListTile(dense: true, title: const Text('Travar rotação da tela'), value: t.lockRot, onChanged: (v) => t.set(() => t.lockRot = v)),
            SwitchListTile(dense: true, title: const Text('Modo foco (esconde painéis)'), value: f, onChanged: (v) { set(() => f = v); onFocus(v); }),
            const SizedBox(height:8),
            OutlinedButton.icon(onPressed:(){ Navigator.pop(context); showCanvasSettings(context, doc); }, icon: const Icon(Icons.texture), label: const Text('Personalizar folha de desenho')),
          ]),
        ),
      ),
    ),
  );
}
