import 'package:flutter/material.dart';
import '../core/brush/tool_state.dart';
import '../core/engine/symmetry.dart';
import 'theme.dart';

void showGuidesPanel(BuildContext context, ToolState t, bool focus, void Function(bool) onFocus) {
  var f = focus;
  showModalBottomSheet(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (_, set) => ListenableBuilder(
        listenable: t,
        builder: (_, __) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Guias e simetria', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final e in {Sym.off: 'Sem simetria', Sym.v: 'Vertical', Sym.h: 'Horizontal', Sym.both: 'Quadrantes'}.entries)
                ChoiceChip(label: Text(e.value), selected: t.sym == e.key, selectedColor: P.violet, onSelected: (_) => t.set(() => t.sym = e.key)),
            ]),
            SwitchListTile(dense: true, title: const Text('Régua (linha reta)'), value: t.line, onChanged: (v) => t.set(() => t.line = v)),
            SwitchListTile(dense: true, title: Text('Grade (${t.gridSize.round()} px)'), value: t.grid, onChanged: (v) => t.set(() => t.grid = v)),
            if (t.grid) Slider(value: t.gridSize, min: 16, max: 256, divisions: 15, onChanged: (v) => t.set(() => t.gridSize = v)),
            SwitchListTile(dense: true, title: const Text('Travar rotação da tela'), value: t.lockRot, onChanged: (v) => t.set(() => t.lockRot = v)),
            SwitchListTile(
                dense: true,
                title: const Text('Modo foco (esconde painéis)'),
                value: f,
                onChanged: (v) {
                  set(() => f = v);
                  onFocus(v);
                }),
          ]),
        ),
      ),
    ),
  );
}
