import 'dart:ui';

/// Suavização exponencial do ponteiro (corrige tremor). amount: 0 (nenhuma) a 0.95.
class Stabilizer {
  final double amount;
  Offset? _p;
  Stabilizer(this.amount);

  Offset add(Offset raw) {
    final cur = _p;
    if (cur == null) return _p = raw;
    final k = 1 - amount.clamp(0.0, 0.95);
    return _p = cur + (raw - cur) * k;
  }
}
