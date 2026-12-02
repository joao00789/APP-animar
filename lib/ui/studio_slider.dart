import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';

class StudioSlider extends StatefulWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String? valueText;
  final IconData? icon;
  final bool compact;
  final ValueChanged<double>? onChanged;

  const StudioSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.valueText,
    this.icon,
    this.compact = false,
  });

  @override
  State<StudioSlider> createState() => _StudioSliderState();
}

class _StudioSliderState extends State<StudioSlider> {
  bool _active = false;

  String get _displayValue =>
      widget.valueText ??
      _formatValue(widget.label, widget.value, widget.max - widget.min);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.fromLTRB(8, widget.compact ? 1 : 6, 8, 0),
      decoration: BoxDecoration(
        color: _active ? accent.withOpacity(.08) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _active ? accent.withOpacity(.35) : Colors.transparent,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: 16, color: _active ? accent : theme.hintColor),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: _active ? accent : theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _active ? accent.withOpacity(.18) : theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 140),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                ),
                child: Text(
                  _displayValue,
                  key: ValueKey(_displayValue),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: _active ? accent : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ]),
          SliderTheme(
            data: theme.sliderTheme.copyWith(
              trackHeight: _active ? 4 : 3,
              thumbShape: RoundSliderThumbShape(
                enabledThumbRadius: _active ? 8 : 7,
                pressedElevation: 4,
              ),
              overlayShape: RoundSliderOverlayShape(
                overlayRadius: _active ? 17 : 14,
              ),
              showValueIndicator: ShowValueIndicator.onlyForDiscrete,
              valueIndicatorShape: const PaddleSliderValueIndicatorShape(),
              valueIndicatorTextStyle: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Slider(
              value: widget.value.clamp(widget.min, widget.max).toDouble(),
              min: widget.min,
              max: widget.max,
              divisions: widget.divisions,
              label: _displayValue,
              onChangeStart: widget.onChanged == null
                  ? null
                  : (_) => setState(() => _active = true),
              onChanged: widget.onChanged,
              onChangeEnd: widget.onChanged == null
                  ? null
                  : (_) => setState(() => _active = false),
            ),
          ),
        ],
      ),
    );
  }

  String _formatValue(String label, double value, double range) {
    final normalized = label.toLowerCase();
    if (normalized.contains('matiz')) {
      return '${value.round()}°';
    }
    if (normalized.contains('rotação') || normalized.contains('ângulo')) {
      return '${(value * 180 / math.pi).round()}°';
    }
    if ([
      'opacidade',
      'fluxo',
      'pressão',
      'dureza',
      'tolerância',
      'suavização',
      'intensidade',
      'qualidade',
      'saturação',
      'luminosidade',
      'valor',
      'alpha',
    ].any((word) => normalized.contains(word))) {
      return '${(value * 100).round()}%';
    }
    if (normalized.contains('tamanho') || normalized.contains('espessura')) {
      return '${value.round()} px';
    }
    if (normalized.contains('halo')) return '${value.toStringAsFixed(1)}×';
    final decimals = range <= 1 ? 2 : 0;
    return value.toStringAsFixed(decimals);
  }
}
