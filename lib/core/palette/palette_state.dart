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
    list.add(Palette(_id(), '${cur.name} cópia', List.of(cur.colors), tint: cur.tint));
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
}
