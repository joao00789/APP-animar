/// Pincéis definidos por dados: novos pincéis/pacotes entram sem mexer no motor.
enum Style { hard, soft, grain, watercolor, bristle, pixel, smudge, neon }

class BrushDef {
  String id, name, cat;
  Style style;
  bool erase, custom, accumulate;
  double size, opacity, flow, smooth, hardness, spacing, texture, rotation,
      pressSize, pressFlow, strength, glow, halo, density;

  BrushDef({
    required this.id,
    required this.name,
    required this.cat,
    required this.style,
    this.erase = false,
    this.custom = false,
    this.accumulate = false,
    this.size = 8,
    this.opacity = 1,
    this.flow = 1,
    this.smooth = .3,
    this.hardness = 1,
    this.spacing = .1,
    this.texture = 0,
    this.rotation = 0,
    this.pressSize = .5,
    this.pressFlow = 0,
    this.strength = 1,
    this.glow = .8,
    this.halo = .8,
    this.density = 1,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'cat': cat, 'style': style.name,
        'erase': erase, 'custom': custom, 'accumulate': accumulate,
        'size': size, 'opacity': opacity,
        'flow': flow, 'smooth': smooth, 'hardness': hardness,
        'spacing': spacing, 'texture': texture, 'rotation': rotation,
        'pressSize': pressSize, 'pressFlow': pressFlow, 'strength': strength,
        'glow': glow, 'halo': halo, 'density': density,
      };

  factory BrushDef.fromJson(Map<String, dynamic> j) {
    double d(String k, double def) => (j[k] as num?)?.toDouble() ?? def;
    return BrushDef(
      id: j['id'] as String,
      name: j['name'] as String,
      cat: j['cat'] as String? ?? 'Meus',
      style: Style.values.firstWhere((s) => s.name == j['style'],
          orElse: () => Style.hard),
      erase: j['erase'] == true,
      custom: j['custom'] == true,
      accumulate: j['accumulate'] == true,
      size: d('size', 8), opacity: d('opacity', 1), flow: d('flow', 1),
      smooth: d('smooth', .3), hardness: d('hardness', 1),
      spacing: d('spacing', .1), texture: d('texture', 0),
      rotation: d('rotation', 0), pressSize: d('pressSize', .5),
      pressFlow: d('pressFlow', 0), strength: d('strength', 1),
      glow: d('glow', .8), halo: d('halo', .8), density: d('density', 1),
    );
  }

  BrushDef copy() => BrushDef.fromJson(toJson());
}

BrushDef _b(String id, String name, String cat, Style st,
        {bool erase = false, double size = 8, double opacity = 1,
        double flow = 1, double smooth = .3, double hardness = 1,
        double spacing = .1, double texture = 0, double pressSize = .5,
        double pressFlow = 0, double strength = 1, double rotation = 0,
        double glow = .8, double halo = .8, double density = 1,
        bool? accumulate}) =>
    BrushDef(id: id, name: name, cat: cat, style: st, erase: erase,
        accumulate: accumulate ??
            (st == Style.soft ||
                st == Style.grain ||
                st == Style.watercolor ||
                st == Style.bristle),
        size: size,
        opacity: opacity, flow: flow, smooth: smooth, hardness: hardness,
        spacing: spacing, texture: texture, pressSize: pressSize,
        pressFlow: pressFlow, strength: strength, rotation: rotation,
        glow: glow, halo: halo, density: density);

/// Pincéis integrados e borrachas; novos estilos podem ser adicionados por dados.
final builtinBrushes = <BrushDef>[
  _b('pencil', 'Lápis', 'Lápis', Style.grain, size: 5, flow: .8, texture: .5, spacing: .12, pressFlow: .6),
  _b('mech', 'Lápis mecânico', 'Lápis', Style.hard, size: 2.5, opacity: .9, pressSize: .1, spacing: .08),
  _b('sketch', 'Lápis de esboço', 'Lápis', Style.grain, size: 8, flow: .5, texture: .8, pressFlow: .8, spacing: .15),
  _b('ink', 'Caneta de tinta', 'Tinta', Style.hard, size: 6, smooth: .5, pressSize: .85, spacing: .06),
  _b('tech', 'Caneta técnica', 'Tinta', Style.hard, size: 3, smooth: .15, pressSize: 0, spacing: .06),
  _b('marker', 'Marcador', 'Tinta', Style.hard, size: 18, opacity: .6, pressSize: .15),
  _b('air', 'Aerógrafo', 'Pintura', Style.soft, size: 40, flow: .15, hardness: 0, spacing: .08, pressFlow: .5),
  _b('water', 'Aquarela', 'Pintura', Style.watercolor, size: 36, opacity: .8, flow: .3, spacing: .1, pressFlow: .4),
  _b('oil', 'Óleo', 'Pintura', Style.bristle, size: 26, flow: .9, texture: .3, spacing: .12, smooth: .4),
  _b('acrylic', 'Acrílica', 'Pintura', Style.bristle, size: 20, texture: .15, spacing: .1),
  _b('softb', 'Pincel macio', 'Pintura', Style.soft, size: 30, flow: .5, hardness: .2, spacing: .08),
  _b('hardb', 'Pincel rígido', 'Pintura', Style.hard, size: 24, spacing: .06),
  _b('texture', 'Pincel textura', 'Pintura', Style.grain, size: 30, texture: 1, flow: .9, spacing: .2, pressSize: .3),
  _b('pixel', 'Pixel', 'Efeitos', Style.pixel, size: 8, spacing: .5, pressSize: 0, smooth: 0),
  _b('neon', 'Neon', 'Efeitos', Style.neon, size: 10, smooth: .45, pressSize: .4),
  _b('power_arc', 'Arco elétrico', 'Efeitos', Style.neon, size: 7, glow: .95, halo: .65, smooth: .6, pressSize: .55),
  _b('power_aura', 'Aura mágica', 'Efeitos', Style.neon, size: 22, glow: .8, halo: 1.35, smooth: .55, pressSize: .25),
  _b('power_burst', 'Pulso de energia', 'Efeitos', Style.neon, size: 15, glow: 1, halo: 1.1, smooth: .25, pressSize: .4),
  _b('smudge', 'Borrar', 'Efeitos', Style.smudge, size: 30, flow: .7, spacing: .12, pressSize: 0),
  _b('eraser', 'Borracha', 'Borrachas', Style.hard, erase: true, size: 20, spacing: .06),
  _b('soft_eraser', 'Borracha suave', 'Borrachas', Style.soft, erase: true, size: 30, hardness: .1, strength: .5, flow: .6, spacing: .08),
  _b('sketch_eraser', 'Borracha de esboço', 'Borrachas', Style.grain, erase: true, size: 26, strength: .35, flow: .5, texture: .5, spacing: .12),
  _b('precision', 'Borracha de precisão', 'Borrachas', Style.hard, erase: true, size: 3, smooth: .1, pressSize: .2, spacing: .05),
];
