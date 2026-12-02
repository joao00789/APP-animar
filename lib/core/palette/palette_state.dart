import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class Palette {
  String id, name;
  int tint;
  bool global;
  List<int> colors;
  Palette(this.id, this.name, this.colors, {this.tint = 0xFF55466F, this.global = true});
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'tint': tint, 'global': global, 'colors': colors};
  factory Palette.fromJson(Map<String, dynamic> j) => Palette(
      j['id'] as String, j['name'] as String, List<int>.from(j['colors'] as List),
      tint: (j['tint'] as int?) ?? 0xFF55466F, global: j['global'] != false);
}

/// Palette Studio: paletas do usuário, salvas em palettes.json.
class PaletteState extends ChangeNotifier {
  final list = <Palette>[];
  int sel = 0;
  Palette get cur => list[sel.clamp(0, list.length - 1)];
  String _id() => 'p${DateTime.now().microsecondsSinceEpoch}';

  Future<File> _f() async =>
      File('${(await getApplicationDocumentsDirectory()).path}/palettes.json');

  Future<void> load() async {
    try {
      final f = await _f();
      if (await f.exists()) {
        final l = jsonDecode(await f.readAsString()) as List;
        list.addAll([for (final e in l) Palette.fromJson(e as Map<String, dynamic>)]);
      }
    } catch (_) {}
    if (list.isEmpty) {
      list.add(Palette(_id(), 'Minha paleta',
          [0xFF30343B, 0xFF34465C, 0xFF38594E, 0xFF704C5A, 0xFF55466F, 0xFF485765, 0xFFE4E2E8]));
    }
    notifyListeners();
  }

  void _commit() {
    notifyListeners();
    () async {
      try {
        await (await _f()).writeAsString(jsonEncode([for (final p in list) p.toJson()]));
      } catch (_) {}
    }();
  }

  void create(String name, [List<Color> cs = const []]) {
    list.add(Palette(_id(), name, [for (final c in cs) c.value]));
    sel = list.length - 1;
    _commit();
  }

  void rename(String n) { cur.name = n; _commit(); }
  void duplicate() {
    list.add(Palette(_id(), '${cur.name} cópia', List.of(cur.colors),
        tint: cur.tint, global: cur.global));
    sel = list.length - 1;
    _commit();
  }
  void delete() {
    if (list.length == 1) { cur.colors.clear(); } else { list.removeAt(sel); sel = 0; }
    _commit();
  }
  void setTint(Color c) { cur.tint = c.value; _commit(); }
  void addColor(Color c) { cur.colors.add(c.value); _commit(); }
  void removeAt(int i) { cur.colors.removeAt(i); _commit(); }
  void edit(int i, Color c) { cur.colors[i] = c.value; _commit(); }
  void move(int i, int d) {
    final j = i + d;
    if (j < 0 || j >= cur.colors.length) return;
    cur.colors.insert(j, cur.colors.removeAt(i));
    _commit();
  }

  void reorder(int from, int to) {
    if (to > from) to -= 1;
    if (from == to || from < 0 || to < 0 || from >= cur.colors.length || to >= cur.colors.length) return;
    cur.colors.insert(to, cur.colors.removeAt(from));
    _commit();
  }

  /// Paletas vinculadas a um projeto (armazenadas junto com ele).
  void loadProjectPalettes(List<dynamic>? data) {
    list.removeWhere((p) => !p.global);
    if (data != null) {
      for (final e in data) {
        final p = Palette.fromJson(e as Map<String, dynamic>);
        p.global = false;
        list.add(p);
      }
    }
    if (list.isEmpty) {
      list.add(Palette(_id(), 'Minha paleta',
          [0xFF30343B, 0xFF34465C, 0xFF38594E, 0xFF704C5A, 0xFF55466F, 0xFF485765, 0xFFE4E2E8]));
    }
    sel = sel.clamp(0, list.length - 1);
    notifyListeners();
  }

  List<Map<String, dynamic>> projectPalettesJson() =>
      [for (final p in list.where((p) => !p.global)) p.toJson()];

  void createProject(String name, [List<Color> cs = const []]) {
    list.add(Palette(_id(), name, [for (final c in cs) c.value], global: false));
    sel = list.length - 1;
    _commit();
  }

  void bump() => _commit();

  String export() => jsonEncode(cur.toJson());
  bool import(String s) {
    try {
      final p = Palette.fromJson(jsonDecode(s) as Map<String, dynamic>)..id = _id();
      list.add(p);
      sel = list.length - 1;
      _commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Extrai cores dominantes de bytes RGBA (amostragem simples por quantização).
  static List<Color> extractFromRgba(List<int> rgba, {int maxColors = 12}) {
    final buckets = <int, int>{}; // quantized -> count
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final a = rgba[i + 3];
      if (a < 40) continue;
      final r = (rgba[i] ~/ 32) * 32;
      final g = (rgba[i + 1] ~/ 32) * 32;
      final b = (rgba[i + 2] ~/ 32) * 32;
      final k = (r << 16) | (g << 8) | b;
      buckets[k] = (buckets[k] ?? 0) + 1;
    }
    final entries = buckets.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final out = <Color>[];
    for (final e in entries) {
      final c = Color(0xFF000000 | e.key);
      bool close = out.any((o) {
        int dr = (o.red - c.red).abs(), dg = (o.green - c.green).abs(), db = (o.blue - c.blue).abs();
        return dr + dg + db < 60;
      });
      if (!close) out.add(c);
      if (out.length >= maxColors) break;
    }
    return out;
  }
}
