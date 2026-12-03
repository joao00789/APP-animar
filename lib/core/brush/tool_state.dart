import 'package:flutter/material.dart';
import '../engine/symmetry.dart';
import '../fill/flood_fill.dart';
import '../fill/gradient_model.dart';
import 'brush_def.dart';
import 'brush_store.dart';

enum Mode { draw, fill, pick }
enum ShapeKind { none, line, rect, ellipse, triangle }

class ToolState extends ChangeNotifier {
  Mode mode = Mode.draw;
  Sym sym = Sym.off;
  bool line = false, grid = false, lockRot = false, rulers = false;
  bool quickShape = true;
  double gridSize = 64;
  ShapeKind shape = ShapeKind.none;
  bool shapeFill = false;
  final fill = FillOptions();
  final grad = GradientModel.def();
  final history = <Color>[];
  void addHistory(Color c) {
    history.remove(c);
    history.insert(0, c);
    if (history.length > 24) history.removeLast();
  }

  BrushDef brush = builtinBrushes.first.copy();
  Color color = const Color(0xFF2B2B33);
  Color? color2;
  final custom = <BrushDef>[];

  void set(VoidCallback f) {
    f();
    notifyListeners();
  }

  void select(BrushDef d) => set(() => brush = d.copy());

  Future<void> loadCustom() async {
    custom
      ..clear()
      ..addAll(await BrushStore.load());
    notifyListeners();
  }

  Future<void> saveCurrent() async {
    final b = brush.copy()
      ..custom = true
      ..cat = 'Meus'
      ..name = '${brush.name} ★'
      ..id = 'c${DateTime.now().microsecondsSinceEpoch}';
    custom.add(b);
    brush = b.copy();
    notifyListeners();
    await BrushStore.save(custom);
  }

  Future<void> removeCustom(BrushDef b) async {
    custom.removeWhere((e) => e.id == b.id);
    notifyListeners();
    await BrushStore.save(custom);
  }
}
