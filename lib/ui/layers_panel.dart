import 'package:flutter/material.dart';
import '../core/engine/document.dart';
import 'studio_slider.dart';
import 'theme.dart';

void showLayersPanel(BuildContext context, Document doc) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => ListenableBuilder(
      listenable: doc,
      builder: (_, __) {
        final n = doc.layers.length;
        return ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * .7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
              child: Row(children: [
                const Text('Camadas',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const Spacer(),
                IconButton(
                    tooltip: 'Nova',
                    onPressed: doc.addLayer,
                    icon: const Icon(Icons.add)),
                IconButton(
                    tooltip: 'Duplicar',
                    onPressed: doc.duplicate,
                    icon: const Icon(Icons.copy_outlined)),
                IconButton(
                    tooltip: 'Mesclar com a de baixo',
                    onPressed: doc.active > 0 ? doc.mergeDown : null,
                    icon: const Icon(Icons.call_merge)),
                IconButton(
                    tooltip: 'Excluir',
                    onPressed: n > 1 ? doc.deleteLayer : null,
                    icon: const Icon(Icons.delete_outline)),
              ]),
            ),
            Flexible(
              child: ReorderableListView.builder(
                shrinkWrap: true,
                buildDefaultDragHandles: false,
                itemCount: n,
                onReorder: (o, nw) {
                  if (nw > o) nw -= 1;
                  if (o != nw) doc.move(n - 1 - o, n - 1 - nw);
                },
                itemBuilder: (_, i) {
                  final li = n - 1 - i, l = doc.layers[li];
                  final sel = li == doc.active;
                  return ListTile(
                    key: ValueKey(l.id),
                    selected: sel,
                    selectedTileColor: P.violet.withOpacity(.45),
                    onTap: () {
                      doc.active = li;
                      doc.changed();
                    },
                    onLongPress: () => _renameLayer(context, doc, l),
                    leading: Container(
                      width: 44,
                      height: 44,
                      color: Colors.white,
                      child: l.img == null
                          ? null
                          : RawImage(image: l.img, fit: BoxFit.contain),
                    ),
                    title: Text(l.name),
                    subtitle: sel
                        ? Row(children: [
                            Expanded(
                              child: StudioSlider(
                                label: 'Opacidade',
                                value: l.opacity,
                                min: 0,
                                max: 1,
                                valueText: '${(l.opacity * 100).round()}%',
                                compact: true,
                                onChanged: (v) {
                                  l.opacity = v;
                                  doc.changed();
                                },
                              ),
                            ),
                            DropdownButton<BlendMode>(
                              value: l.blend,
                              underline: const SizedBox(),
                              items: [
                                for (final e in blendModes.entries)
                                  DropdownMenuItem(
                                      value: e.value, child: Text(e.key))
                              ],
                              onChanged: (v) {
                                l.blend = v!;
                                doc.changed();
                              },
                            ),
                          ])
                        : null,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          icon: Icon(l.visible
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () {
                            l.visible = !l.visible;
                            doc.changed();
                          }),
                      IconButton(
                          icon: Icon(l.locked ? Icons.lock : Icons.lock_open),
                          onPressed: () {
                            l.locked = !l.locked;
                            doc.changed();
                          }),
                      ReorderableDragStartListener(
                          index: i, child: const Icon(Icons.drag_handle)),
                    ]),
                  );
                },
              ),
            ),
          ]),
        );
      },
    ),
  );
}

Future<void> _renameLayer(BuildContext context, Document doc, Layer layer) async {
  final controller = TextEditingController(text: layer.name);
  final name = await showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Renomear camada'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Nome'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
  controller.dispose();
  if (name == null || name.isEmpty) return;
  layer.name = name;
  doc.changed();
}
