import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'brush_def.dart';

/// Pincéis personalizados: persistem em brushes.json (valem para todos os projetos).
class BrushStore {
  static Future<File> _f() async =>
      File('${(await getApplicationDocumentsDirectory()).path}/brushes.json');

  static Future<List<BrushDef>> load() async {
    try {
      final f = await _f();
      if (!await f.exists()) return [];
      final l = jsonDecode(await f.readAsString()) as List;
      return [for (final e in l) BrushDef.fromJson(e as Map<String, dynamic>)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<BrushDef> l) async {
    try {
      await (await _f())
          .writeAsString(jsonEncode([for (final b in l) b.toJson()]));
    } catch (_) {}
  }
}
