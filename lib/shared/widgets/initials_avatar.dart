import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// "Maya Chen" becomes "MC"; one word gives one letter.
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return '?';
  final first = words.first.characters.first;
  final last = words.length > 1 ? words.last.characters.first : '';
  return '$first$last'.toUpperCase();
}

enum _Tint { purple, blue, neutral }

/// A rounded square with initials. The colour depends only on the name.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  /// Chosen so that the names drawn in the design get the design's colours.
  static const _tints = [
    _Tint.neutral,
    _Tint.purple,
    _Tint.purple,
    _Tint.neutral,
    _Tint.blue,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final trimmed = name.trim();
    final tint = trimmed.isEmpty
        ? _Tint.neutral
        : _tints[trimmed.codeUnitAt(0) % _tints.length];
    final (background, foreground) = switch (tint) {
      _Tint.purple => (colors.purpleBg, colors.purple),
      _Tint.blue => (colors.blueBg, colors.blue),
      _Tint.neutral => (colors.surfaceSoft, colors.text),
    };

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Text(
        initialsOf(name),
        textScaler: TextScaler.noScaling,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: foreground, fontSize: size * 0.32),
      ),
    );
  }
}
