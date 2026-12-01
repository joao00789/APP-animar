import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../engine/document.dart';
import '../export/exporter.dart';

class ProjectInfo {
  final String id, name, folder, thumb;
  final int w, h, modified;
  ProjectInfo(this.id, this.name, this.folder, this.thumb, this.w, this.h, this.modified);
}

/// Formato .sanim: uma pasta por projeto com manifest.json (+ .bak), thumb.png
/// e um PNG por camada/quadro. Gravação incremental e atômica (autosave seguro).
class ProjectStore {
  static final _done = <String>{};
  static Future<void>? _last;

  static Future<Directory> _root() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/projects');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  static Future<Map<String, dynamic>?> _manifest(Directory d) async {
    for (final n in ['manifest.json', 'manifest.bak']) {
      try {
        final f = File('${d.path}/$n');
        if (f.existsSync()) return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      } catch (_) {}
    }
    return null;
  }

  static Future<void> _writeManifest(Directory dir, Map<String, dynamic> m) async {
    final tmp = File('${dir.path}/manifest.tmp');
    await tmp.writeAsString(jsonEncode(m));
    final cur = File('${dir.path}/manifest.json');
    if (cur.existsSync()) await cur.copy('${dir.path}/manifest.bak');
    await tmp.rename(cur.path);
  }

  static Future<List<ProjectInfo>> list() async {
    final out = <ProjectInfo>[];
    for (final e in (await _root()).listSync()) {
      if (e is! Directory) continue;
      final m = await _manifest(e);
      if (m == null) continue;
      out.add(ProjectInfo(m['id'], m['name'], m['folder'] ?? '', '${e.path}/thumb.png', m['w'], m['h'], m['modified']));
    }
    out.sort((a, b) => b.modified.compareTo(a.modified));
    return out;
  }

  static Future<void> save(Document d) {
    final previous = _last;
    final next = previous == null
        ? _save(d)
        : previous.then(
            (_) => _save(d),
            onError: (Object _, StackTrace __) => _save(d),
          );
    _last = next;
    return next;
  }

  static Future<void> _save(Document d) async {
    d.flush();
    final dir = Directory('${(await _root()).path}/${d.id}')..createSync(recursive: true);
    final keep = <String>{'thumb.png'};
    final frames = <Map<String, dynamic>>[];
    for (final f in d.frames) {
      final files = <String, String>{};
      for (final l in d.layers) {
        final im = f.imgs[l.id];
        if (im == null) continue;
        final n = 'f${f.id}_l${l.id}.png';
        keep.add(n);
        final key = '${identityHashCode(im)}:${d.id}:$n';
        if (!_done.contains(key)) {
          await File('${dir.path}/$n').writeAsBytes(await Exporter.png(im));
          _done.add(key);
        }
        files['${l.id}'] = n;
      }
      frames.add({'hold': f.hold, 'files': files});
    }
    final th = await Exporter.render(d, 0, 256 / math.max(d.w, d.h), false);
    await File('${dir.path}/thumb.png').writeAsBytes(await Exporter.png(th));
    await _writeManifest(dir, {
      'v': 1, 'id': d.id, 'name': d.name, 'folder': d.folder, 'w': d.w, 'h': d.h,
      'fps': d.fps, 'loop': d.loop, 'next': d.nextId,
      'modified': DateTime.now().millisecondsSinceEpoch,
      'layers': [
        for (final l in d.layers)
          {'id': l.id, 'name': l.name, 'visible': l.visible, 'locked': l.locked,
           'opacity': l.opacity, 'blend': l.blend.index}
      ],
      'frames': frames,
      'palettes': d.projectPalettes,
      'paper': {'tex': d.paperTex, 'tint': d.paperTint, 'intensity': d.paperIntensity},
    });
    for (final f in dir.listSync()) {
      if (f is File && f.path.endsWith('.png') && !keep.contains(f.uri.pathSegments.last)) f.deleteSync();
    }
  }

  static Future<Document?> load(String id) async {
    final dir = Directory('${(await _root()).path}/$id');
    final m = await _manifest(dir);
    if (m == null) return null;
    final d = Document(m['w'], m['h'], id: id, name: m['name'], blank: true)
      ..folder = m['folder'] ?? ''
      ..fps = m['fps']
      ..loop = m['loop'];
    d.layers.addAll([
      for (final l in m['layers'])
        Layer(l['id'], l['name'])
          ..visible = l['visible']
          ..locked = l['locked']
          ..opacity = (l['opacity'] as num).toDouble()
          ..blend = BlendMode.values[l['blend']]
    ]);
    d.setNext(m['next']);
    d.projectPalettes = (m['palettes'] as List?) ?? [];
    final ppr = m['paper'] as Map?;
    if (ppr != null) {
      d.paperTex = ppr['tex'] as String? ?? 'plain';
      d.paperTint = ppr['tint'] as int? ?? 0xFFFFFFFF;
      d.paperIntensity = (ppr['intensity'] as num?)?.toDouble() ?? 0.15;
    }
    d.frames.clear();
    for (final f in m['frames']) {
      final fr = Frame()..hold = f['hold'];
      for (final e in (f['files'] as Map).entries) {
        try {
          final codec = await ui.instantiateImageCodec(await File('${dir.path}/${e.value}').readAsBytes());
          fr.imgs[int.parse(e.key)] = (await codec.getNextFrame()).image;
        } catch (_) {}
      }
      d.frames.add(fr);
    }
    if (d.frames.isEmpty) d.frames.add(Frame());
    d.reload();
    return d;
  }

  static Future<void> delete(String id) async {
    final d = Directory('${(await _root()).path}/$id');
    if (d.existsSync()) d.deleteSync(recursive: true);
  }

  static Future<void> _patch(String id, void Function(Map<String, dynamic>) f) async {
    final dir = Directory('${(await _root()).path}/$id');
    final m = await _manifest(dir);
    if (m == null) return;
    f(m);
    await _writeManifest(dir, m);
  }

  static Future<void> rename(String id, String name) => _patch(id, (m) => m['name'] = name);
  static Future<void> setFolder(String id, String folder) => _patch(id, (m) => m['folder'] = folder);

  static Future<void> duplicate(String id) async {
    final root = await _root(), src = Directory('${root.path}/$id');
    final nid = 'd${DateTime.now().microsecondsSinceEpoch}';
    final dst = Directory('${root.path}/$nid')..createSync();
    for (final f in src.listSync()) {
      if (f is File) await f.copy('${dst.path}/${f.uri.pathSegments.last}');
    }
    await _patch(nid, (m) {
      m['id'] = nid;
      m['name'] = '${m['name']} cópia';
    });
  }
}
