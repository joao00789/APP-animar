import 'dart:ui';

enum Sym { off, v, h, both }

/// Espelhos (além do traço original) em torno do centro do documento.
List<Offset Function(Offset)> mirrorFns(Sym s, double w, double h) {
  Offset v(Offset p) => Offset(w - p.dx, p.dy);
  Offset hz(Offset p) => Offset(p.dx, h - p.dy);
  Offset both(Offset p) => Offset(w - p.dx, h - p.dy);
  switch (s) {
    case Sym.off:
      return [];
    case Sym.v:
      return [v];
    case Sym.h:
      return [hz];
    case Sym.both:
      return [v, hz, both];
  }
}
