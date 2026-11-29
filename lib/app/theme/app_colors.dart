import 'package:material_ui/material_ui.dart';

/// The design's colours. Read them with `context.colors.<name>`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceSoft,
    required this.sheet,
    required this.header,
    required this.input,
    required this.border,
    required this.navBar,
    required this.segmentSelected,
    required this.hero,
    required this.onHero,
    required this.onHeroMuted,
    required this.heroChip,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.text,
    required this.textMuted,
    required this.danger,
    required this.dangerBg,
    required this.warning,
    required this.warningBg,
    required this.success,
    required this.successBg,
    required this.purple,
    required this.purpleBg,
    required this.blue,
    required this.blueBg,
    required this.pipelineNew,
    required this.pipelineContacted,
    required this.pipelineQualified,
    required this.pipelineFollowUp,
    required this.dotReceived,
    required this.dotPending,
    required this.dotOverdue,
    required this.chartBar,
  });

  final Color background, surface, surfaceMuted, surfaceSoft;

  /// Background of bottom sheets and of the top header.
  final Color sheet, header;
  final Color input, border, navBar, segmentSelected;

  /// The dark green cards, and what is drawn on them.
  final Color hero, onHero, onHeroMuted, heroChip;

  /// [primary] is for main buttons, [accent] is the lime highlight.
  final Color primary, onPrimary, accent, onAccent;
  final Color text, textMuted;
  final Color danger, dangerBg, warning, warningBg, success, successBg;
  final Color purple, purpleBg, blue, blueBg;

  /// Lead pipeline segments, one per lead stage.
  final Color pipelineNew,
      pipelineContacted,
      pipelineQualified,
      pipelineFollowUp;

  /// Payment legend dots.
  final Color dotReceived, dotPending, dotOverdue;

  /// Cash flow bars that are not the current month.
  final Color chartBar;

  static const light = AppColors(
    background: Color(0xFFFBFBFB),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEFF1EE),
    surfaceSoft: Color(0xFFF5F7F4),
    sheet: Color(0xFFFBFBFB),
    header: Color(0xFFFBFBFB),
    input: Color(0xFFFFFFFF),
    border: Color(0xFFEDEDED),
    navBar: Color(0xFFFFFFFF),
    segmentSelected: Color(0xFFFFFFFF),
    hero: Color(0xFF293B2F),
    onHero: Color(0xFFFFFFFF),
    onHeroMuted: Color(0xFFA9B5AC),
    heroChip: Color(0xFF3F4F44),
    primary: Color(0xFF293B2F),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFD9F270),
    onAccent: Color(0xFF161F1A),
    text: Color(0xFF161F1A),
    textMuted: Color(0xFF707571),
    danger: Color(0xFFA64B3A),
    dangerBg: Color(0xFFFFF0EB),
    warning: Color(0xFF8F6718),
    warningBg: Color(0xFFFFF4D9),
    success: Color(0xFF429976),
    successBg: Color(0xFFE5F6EC),
    purple: Color(0xFF5749AD),
    purpleBg: Color(0xFFEEECFF),
    blue: Color(0xFF406B8C),
    blueBg: Color(0xFFEAF3FA),
    pipelineNew: Color(0xFFD9F270),
    pipelineContacted: Color(0xFFA8C980),
    pipelineQualified: Color(0xFF869F89),
    pipelineFollowUp: Color(0xFFE59B70),
    dotReceived: Color(0xFF75CFA9),
    dotPending: Color(0xFFEDC066),
    dotOverdue: Color(0xFFEE8070),
    chartBar: Color(0xFFCBD6C8),
  );

  static const dark = AppColors(
    background: Color(0xFF0E1410),
    surface: Color(0xFF161F1A),
    surfaceMuted: Color(0xFF0E1410),
    surfaceSoft: Color(0xFF1D271F),
    sheet: Color(0xFF161F1A),
    header: Color(0xFF161F1A),
    input: Color(0xFF1D271F),
    border: Color(0xFF232D26),
    navBar: Color(0xFF111A15),
    segmentSelected: Color(0xFF2A372E),
    hero: Color(0xFF1F3327),
    onHero: Color(0xFFFFFFFF),
    onHeroMuted: Color(0xFFA9B5AC),
    heroChip: Color(0xFF34483B),
    primary: Color(0xFFD9F270),
    onPrimary: Color(0xFF161F1A),
    accent: Color(0xFFD9F270),
    onAccent: Color(0xFF161F1A),
    text: Color(0xFFE9EFEB),
    textMuted: Color(0xFF97A09B),
    danger: Color(0xFFEC9C92),
    dangerBg: Color(0xFF3A1D19),
    warning: Color(0xFFF0C066),
    warningBg: Color(0xFF32280C),
    success: Color(0xFF75CFA9),
    successBg: Color(0xFF16382A),
    purple: Color(0xFFB5AEF5),
    purpleBg: Color(0xFF262243),
    blue: Color(0xFF8FC0E0),
    blueBg: Color(0xFF172838),
    pipelineNew: Color(0xFFD9F270),
    pipelineContacted: Color(0xFFA8C980),
    pipelineQualified: Color(0xFF869F89),
    pipelineFollowUp: Color(0xFFE59B70),
    dotReceived: Color(0xFF75CFA9),
    dotPending: Color(0xFFEDC066),
    dotOverdue: Color(0xFFEE8070),
    chartBar: Color(0xFF33433A),
  );

  /// There are only the two palettes above, so there is nothing to override.
  @override
  AppColors copyWith() => this;

  /// Switches palette halfway through a theme change instead of blending.
  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
