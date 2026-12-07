import 'package:flutter/material.dart';
import 'realistic_nav_icons.dart';

enum UiNavLayout {
  classicRail,
  dargWorkspace,
}

enum NavIconAnimStyle {
  realistic3d,
}

enum HeaderLogoArrangement {
  leftPair,
}

enum ModeSwitchStyle {
  classicAmber,
}

enum GroupCardStyle {
  classicList,
}

enum IntroVisualStyle {
  classicCourt,
}

class DargPalette {
  static const Color canvasBg = Color(0xFFF1F4F9);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color subPanelBg = Color(0xFFF8FAFC);
  static const Color crimsonHeaderStart = Color(0xFF1E293B);
  static const Color crimsonHeaderEnd = Color(0xFF334155);
  static const Color crimsonAction = Color(0xFF2B6CB0);
  static const Color royalBlue = Color(0xFF3B6E8C);
  static const Color softBlueTint = Color(0xFFEBF4F8);
  static const Color softBlueBorder = Color(0xFFC6DCE8);
  static const Color mintTint = Color(0xFFE6F4EF);
  static const Color mintText = Color(0xFF236B58);
  static const Color slateDark = Color(0xFF334155);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color borderLight = Color(0xFFD6DFEB);
}

class UiTemplateSpec {
  final String id;
  final String name;
  final String subtitle;
  final String badge;
  final UiNavLayout layout;
  final NavIconAnimStyle iconAnimStyle;
  final HeaderLogoArrangement logoArrangement;
  final ModeSwitchStyle modeSwitchStyle;
  final GroupCardStyle groupCardStyle;
  final IntroVisualStyle introStyle;
  final String? fontFamily;
  final Color primaryColor;
  final Color accentColor;
  final List<Color> headerGradient;
  final Color headerBorderColor;
  final bool lightHeaderText;
  final Color? darkCanvas;
  final bool forceDark;
  final double cardRadius;
  final IconData previewIcon;

  // DARG arayuzunde tum buton, kart, yuzey ve kenarlik renklerini temaya gore belirleyen alanlar
  final Color canvasBg;
  final Color surfaceColor;
  final Color subPanelColor;
  final Color borderColor;
  final Color softTintBg;
  final Color softTintBorder;
  final Color primaryButtonBg;
  final Color primaryButtonFg;
  final Color secondaryButtonBg;
  final Color secondaryButtonFg;
  final Color textPrimaryColor;
  final Color textMutedColor;

  const UiTemplateSpec({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.badge,
    required this.layout,
    required this.iconAnimStyle,
    this.logoArrangement = HeaderLogoArrangement.leftPair,
    this.modeSwitchStyle = ModeSwitchStyle.classicAmber,
    this.groupCardStyle = GroupCardStyle.classicList,
    this.introStyle = IntroVisualStyle.classicCourt,
    this.fontFamily,
    required this.primaryColor,
    required this.accentColor,
    required this.headerGradient,
    required this.headerBorderColor,
    this.lightHeaderText = false,
    this.darkCanvas,
    this.forceDark = false,
    this.cardRadius = 16,
    required this.previewIcon,
    this.canvasBg = DargPalette.canvasBg,
    this.surfaceColor = DargPalette.surfaceWhite,
    this.subPanelColor = DargPalette.subPanelBg,
    this.borderColor = DargPalette.borderLight,
    this.softTintBg = DargPalette.softBlueTint,
    this.softTintBorder = DargPalette.softBlueBorder,
    this.primaryButtonBg = DargPalette.crimsonAction,
    this.primaryButtonFg = Colors.white,
    this.secondaryButtonBg = DargPalette.softBlueTint,
    this.secondaryButtonFg = DargPalette.royalBlue,
    this.textPrimaryColor = DargPalette.textPrimary,
    this.textMutedColor = DargPalette.textMuted,
  });
}

class AppUiTemplates {
  static String _activeId = 'classic';

  static String get activeId => _activeId;
  static UiTemplateSpec get active => byId(_activeId);
  static bool get isDargActive => _activeId != 'classic';

  static void setActiveId(String id) {
    _activeId = all.any((e) => e.id == id) ? id : 'classic';
  }

  /// Klasik Zumrut ('classic') haric 5 DARG temasi:
  /// 1) darg: Celik Mavisi & Arduvaz (Soft Kurumsal)
  /// 2) neon_amethyst: Neon Mor & Siyah (Koyu Tema)
  /// 3) arctic_ice: Buz Mavisi & Beyaz (Aydinlik Tema)
  /// 4) sage_slate: Adacayi Yesili & Arduvaz (Soft Doga)
  /// 5) amber_bronze: Kehribar & Bronz (Sicak Soft)
  static const List<UiTemplateSpec> all = <UiTemplateSpec>[
    UiTemplateSpec(
      id: 'classic',
      name: 'Klasik Zümrüt',
      subtitle: 'Standart zümrüt masaüstü arayüzü',
      badge: 'Klasik',
      layout: UiNavLayout.classicRail,
      iconAnimStyle: NavIconAnimStyle.realistic3d,
      primaryColor: Color(0xFF00695C),
      accentColor: Color(0xFF26A69A),
      headerGradient: [Color(0xFFFFFFFF), Color(0xFFF3F8F7)],
      headerBorderColor: Color(0x3300695C),
      lightHeaderText: false,
      cardRadius: 16,
      previewIcon: Icons.view_sidebar_outlined,
    ),
    UiTemplateSpec(
      id: 'darg',
      name: 'DARG Çelik & Arduvaz',
      subtitle: 'Soft çelik mavisi butonlar ve sade bordro paneli',
      badge: 'DARG 1',
      layout: UiNavLayout.dargWorkspace,
      iconAnimStyle: NavIconAnimStyle.realistic3d,
      primaryColor: Color(0xFF3B6E8C),
      accentColor: Color(0xFF2B6CB0),
      headerGradient: [Color(0xFF1E293B), Color(0xFF334155)],
      headerBorderColor: Color(0xFF3B6E8C),
      lightHeaderText: true,
      cardRadius: 16,
      previewIcon: Icons.receipt_long_rounded,
      canvasBg: Color(0xFFF1F4F9),
      surfaceColor: Color(0xFFFFFFFF),
      subPanelColor: Color(0xFFF8FAFC),
      borderColor: Color(0xFFD6DFEB),
      softTintBg: Color(0xFFEBF4F8),
      softTintBorder: Color(0xFFC6DCE8),
      primaryButtonBg: Color(0xFF2B6CB0),
      primaryButtonFg: Colors.white,
      secondaryButtonBg: Color(0xFFEBF4F8),
      secondaryButtonFg: Color(0xFF2B6CB0),
      textPrimaryColor: Color(0xFF0F172A),
      textMutedColor: Color(0xFF64748B),
    ),
    UiTemplateSpec(
      id: 'neon_amethyst',
      name: 'DARG Neon Mor & Siyah',
      subtitle: 'Koyu zemin üzerinde neon mor buton ve vurgular',
      badge: 'DARG 2',
      layout: UiNavLayout.dargWorkspace,
      iconAnimStyle: NavIconAnimStyle.realistic3d,
      primaryColor: Color(0xFFA855F7),
      accentColor: Color(0xFFC084FC),
      headerGradient: [Color(0xFF12091E), Color(0xFF2A1246)],
      headerBorderColor: Color(0xFFA855F7),
      lightHeaderText: true,
      darkCanvas: Color(0xFF0B0B10),
      forceDark: true,
      cardRadius: 18,
      previewIcon: Icons.auto_awesome_rounded,
      canvasBg: Color(0xFF0B0B10),
      surfaceColor: Color(0xFF151320),
      subPanelColor: Color(0xFF1D192B),
      borderColor: Color(0xFF3B2B54),
      softTintBg: Color(0xFF26193B),
      softTintBorder: Color(0xFF7E22CE),
      primaryButtonBg: Color(0xFF9333EA),
      primaryButtonFg: Colors.white,
      secondaryButtonBg: Color(0xFF26193B),
      secondaryButtonFg: Color(0xFFD8B4FE),
      textPrimaryColor: Color(0xFFF8FAFC),
      textMutedColor: Color(0xFFC4B5FD),
    ),
    UiTemplateSpec(
      id: 'arctic_ice',
      name: 'DARG Buz Mavisi & Beyaz',
      subtitle: 'Açık zemin üzerinde cam gibi buz mavisi butonlar',
      badge: 'DARG 3',
      layout: UiNavLayout.dargWorkspace,
      iconAnimStyle: NavIconAnimStyle.realistic3d,
      primaryColor: Color(0xFF0284C7),
      accentColor: Color(0xFF38BDF8),
      headerGradient: [Color(0xFF0C4A6E), Color(0xFF0369A1)],
      headerBorderColor: Color(0xFF38BDF8),
      lightHeaderText: true,
      cardRadius: 18,
      previewIcon: Icons.ac_unit_rounded,
      canvasBg: Color(0xFFF0F9FF),
      surfaceColor: Color(0xFFFFFFFF),
      subPanelColor: Color(0xFFF5FAFF),
      borderColor: Color(0xFFBAE6FD),
      softTintBg: Color(0xFFE0F2FE),
      softTintBorder: Color(0xFF7DD3FC),
      primaryButtonBg: Color(0xFF0284C7),
      primaryButtonFg: Colors.white,
      secondaryButtonBg: Color(0xFFE0F2FE),
      secondaryButtonFg: Color(0xFF0369A1),
      textPrimaryColor: Color(0xFF0F172A),
      textMutedColor: Color(0xFF475569),
    ),
    UiTemplateSpec(
      id: 'sage_slate',
      name: 'DARG Adaçayı & Arduvaz',
      subtitle: 'Gözü dinlendiren yumuşak adaçayı ve arduvaz butonlar',
      badge: 'DARG 4',
      layout: UiNavLayout.dargWorkspace,
      iconAnimStyle: NavIconAnimStyle.realistic3d,
      primaryColor: Color(0xFF2E7D6B),
      accentColor: Color(0xFF4C9A88),
      headerGradient: [Color(0xFF1F332E), Color(0xFF2F4F47)],
      headerBorderColor: Color(0xFF4C9A88),
      lightHeaderText: true,
      cardRadius: 16,
      previewIcon: Icons.spa_rounded,
      canvasBg: Color(0xFFF2F6F4),
      surfaceColor: Color(0xFFFFFFFF),
      subPanelColor: Color(0xFFF7FAF8),
      borderColor: Color(0xFFC8DDD6),
      softTintBg: Color(0xFFE3EFEA),
      softTintBorder: Color(0xFFA7CFC0),
      primaryButtonBg: Color(0xFF2E7D6B),
      primaryButtonFg: Colors.white,
      secondaryButtonBg: Color(0xFFE3EFEA),
      secondaryButtonFg: Color(0xFF236253),
      textPrimaryColor: Color(0xFF13221E),
      textMutedColor: Color(0xFF526962),
    ),
    UiTemplateSpec(
      id: 'amber_bronze',
      name: 'DARG Kehribar & Bronz',
      subtitle: 'Sıcak kehribar ve bronz tonlu dengeli buton paleti',
      badge: 'DARG 5',
      layout: UiNavLayout.dargWorkspace,
      iconAnimStyle: NavIconAnimStyle.realistic3d,
      primaryColor: Color(0xFFB45309),
      accentColor: Color(0xFFD97706),
      headerGradient: [Color(0xFF3B2314), Color(0xFF6B3E1E)],
      headerBorderColor: Color(0xFFD97706),
      lightHeaderText: true,
      cardRadius: 16,
      previewIcon: Icons.workspace_premium_rounded,
      canvasBg: Color(0xFFFAF6F0),
      surfaceColor: Color(0xFFFFFFFF),
      subPanelColor: Color(0xFFFCF9F5),
      borderColor: Color(0xFFE6D5BE),
      softTintBg: Color(0xFFFEF3C7),
      softTintBorder: Color(0xFFFCD34D),
      primaryButtonBg: Color(0xFFB45309),
      primaryButtonFg: Colors.white,
      secondaryButtonBg: Color(0xFFFEF3C7),
      secondaryButtonFg: Color(0xFF92400E),
      textPrimaryColor: Color(0xFF1F1610),
      textMutedColor: Color(0xFF6E5A4B),
    ),
  ];

  static UiTemplateSpec byId(String id) {
    return all.firstWhere((e) => e.id == id, orElse: () => all.first);
  }

  static (Color, Color) tabColorsFor(int index, UiTemplateSpec spec) {
    if (spec.id != 'classic') {
      return (spec.primaryButtonBg, spec.primaryColor);
    }
    return (spec.primaryColor, spec.accentColor);
  }

  static ThemeData applyToTheme(ThemeData base, UiTemplateSpec spec) {
    setActiveId(spec.id);
    if (spec.id == 'classic') return base;

    final brightness = spec.forceDark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: spec.primaryButtonBg,
      primary: spec.primaryButtonBg,
      onPrimary: spec.primaryButtonFg,
      primaryContainer: spec.softTintBg,
      onPrimaryContainer: spec.secondaryButtonFg,
      secondary: spec.primaryColor,
      onSecondary: Colors.white,
      surface: spec.surfaceColor,
      onSurface: spec.textPrimaryColor,
      onSurfaceVariant: spec.textMutedColor,
      outline: spec.borderColor,
      outlineVariant: spec.borderColor,
      brightness: brightness,
    );

    return base.copyWith(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: spec.canvasBg,
      canvasColor: spec.surfaceColor,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: spec.surfaceColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.black.withOpacity(spec.forceDark ? 0.25 : 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(spec.cardRadius),
          side: BorderSide(color: spec.borderColor, width: 1.15),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: spec.surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: spec.borderColor, width: 1.2),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: spec.surfaceColor,
        labelStyle: TextStyle(
          color: spec.textMutedColor,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
        hintStyle: TextStyle(
          color: spec.textMutedColor,
          fontSize: 13,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: spec.borderColor, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: spec.borderColor, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: spec.primaryButtonBg, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: spec.primaryButtonBg,
          foregroundColor: spec.primaryButtonFg,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: spec.primaryButtonBg,
          foregroundColor: spec.primaryButtonFg,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: spec.textPrimaryColor,
          backgroundColor: spec.surfaceColor,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: BorderSide(color: spec.borderColor, width: 1.2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: spec.secondaryButtonFg,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: spec.primaryButtonBg,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: spec.softTintBg,
        selectedColor: spec.primaryButtonBg,
        labelStyle: TextStyle(color: spec.secondaryButtonFg, fontWeight: FontWeight.w700),
        side: BorderSide(color: spec.softTintBorder),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return spec.primaryButtonFg;
          return spec.textMutedColor;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return spec.primaryButtonBg;
          return spec.borderColor;
        }),
      ),
      dividerTheme: DividerThemeData(
        color: spec.borderColor,
        thickness: 1,
      ),
    );
  }
}

class UiTemplateAppBarBackground extends StatelessWidget {
  final UiTemplateSpec spec;

  const UiTemplateAppBarBackground({super.key, required this.spec});

  @override
  Widget build(BuildContext context) {
    if (spec.id == 'classic') {
      return const SizedBox.shrink();
    }
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: spec.headerGradient,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
    );
  }
}

IconData modernNavIconFor(int index, {required bool selected, required UiNavLayout layout}) {
  switch (index) {
    case 0:
      return selected ? Icons.workspace_premium_rounded : Icons.workspace_premium_outlined;
    case 1:
      return selected ? Icons.groups_rounded : Icons.groups_outlined;
    case 2:
      return selected ? Icons.sports_tennis_rounded : Icons.sports_tennis_outlined;
    case 3:
      return selected ? Icons.leaderboard_rounded : Icons.leaderboard_outlined;
    default:
      return selected ? Icons.badge_rounded : Icons.badge_outlined;
  }
}

class AnimatedTemplateNavIcon extends StatelessWidget {
  final int index;
  final bool selected;
  final UiTemplateSpec spec;
  final double size;

  const AnimatedTemplateNavIcon({
    super.key,
    required this.index,
    required this.selected,
    required this.spec,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return RealisticNavIcon(
      index: index,
      selected: selected,
      size: size,
    );
  }
}

class DargLayoutView extends StatelessWidget {
  final UiTemplateSpec spec;
  final bool isWide;
  final int navIndex;
  final List<String> navLabels;
  final ValueChanged<int> onSelectNav;
  final Widget content;
  final Widget developerBadge;

  const DargLayoutView({
    super.key,
    required this.spec,
    required this.isWide,
    required this.navIndex,
    required this.navLabels,
    required this.onSelectNav,
    required this.content,
    required this.developerBadge,
  });

  static IconData _sectionIcon(int idx) {
    switch (idx) {
      case 0:
        return Icons.assignment_turned_in_rounded;
      case 1:
        return Icons.groups_rounded;
      case 2:
        return Icons.sports_tennis_rounded;
      case 3:
        return Icons.analytics_rounded;
      default:
        return Icons.verified_user_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isWide) {
      return Container(
        color: spec.canvasBg,
        child: ClipRect(child: content),
      );
    }

    return Container(
      color: spec.canvasBg,
      child: Row(
        children: [
          Container(
            width: 174,
            margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: spec.surfaceColor,
              borderRadius: BorderRadius.circular(spec.cardRadius),
              border: Border.all(color: spec.borderColor, width: 1.15),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(spec.forceDark ? 0.25 : 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: navLabels.length,
                    itemBuilder: (ctx, i) {
                      final selected = i == navIndex;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(11),
                          onTap: () => onSelectNav(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? spec.softTintBg
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: selected
                                    ? spec.primaryButtonBg
                                    : Colors.transparent,
                                width: selected ? 1.3 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? spec.primaryButtonBg
                                        : spec.subPanelColor,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: selected
                                          ? spec.primaryButtonBg
                                          : spec.borderColor,
                                    ),
                                  ),
                                  child: Icon(
                                    _sectionIcon(i),
                                    size: 15,
                                    color: selected
                                        ? spec.primaryButtonFg
                                        : spec.primaryButtonBg,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    navLabels[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: selected
                                          ? spec.secondaryButtonFg
                                          : spec.textPrimaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: developerBadge,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 10, 10, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: spec.canvasBg,
                  borderRadius: BorderRadius.circular(spec.cardRadius),
                ),
                clipBehavior: Clip.antiAlias,
                child: content,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UiTemplateBodyShell extends StatelessWidget {
  final UiTemplateSpec spec;
  final bool isWide;
  final int navIndex;
  final List<String> navLabels;
  final ValueChanged<int> onSelectNav;
  final Widget content;
  final Widget developerBadge;

  const UiTemplateBodyShell({
    super.key,
    required this.spec,
    required this.isWide,
    required this.navIndex,
    required this.navLabels,
    required this.onSelectNav,
    required this.content,
    required this.developerBadge,
  });

  @override
  Widget build(BuildContext context) {
    if (!isWide) {
      return ClipRect(child: content);
    }

    if (spec.layout == UiNavLayout.dargWorkspace) {
      return DargLayoutView(
        spec: spec,
        isWide: isWide,
        navIndex: navIndex,
        navLabels: navLabels,
        onSelectNav: onSelectNav,
        content: content,
        developerBadge: developerBadge,
      );
    }

    return Row(
      children: [
        LayoutBuilder(
          builder: (railCtx, railConstraints) {
            final showDeveloperFooter =
                MediaQuery.of(railCtx).size.height >= 640 &&
                railConstraints.maxHeight >= 560;
            final compactRail = railConstraints.maxHeight < 480;
            final double railIconSize = compactRail ? 24 : 30;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: railConstraints.maxHeight),
                child: IntrinsicHeight(
                  child: NavigationRail(
                    selectedIndex: navIndex,
                    onDestinationSelected: onSelectNav,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (int i = 0; i < navLabels.length; i++)
                        NavigationRailDestination(
                          icon: RealisticNavIcon(index: i, selected: false, size: railIconSize),
                          selectedIcon: RealisticNavIcon(index: i, selected: true, size: railIconSize),
                          label: Text(
                            navLabels[i],
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    trailing: showDeveloperFooter
                        ? Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12, left: 6, right: 6),
                                child: developerBadge,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            );
          },
        ),
        Expanded(child: ClipRect(child: content)),
      ],
    );
  }
}

Future<void> showUiTemplatePickerDialog(
  BuildContext context, {
  required String currentTemplateId,
  required ValueChanged<String> onSelect,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      final activeSpec = AppUiTemplates.byId(currentTemplateId);
      final isDarg = activeSpec.id != 'classic';
      final cs = Theme.of(ctx).colorScheme;
      return AlertDialog(
        backgroundColor: isDarg ? activeSpec.surfaceColor : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 16, 14, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: isDarg ? activeSpec.softTintBg : cs.primaryContainer,
              child: Icon(
                Icons.dashboard_customize_rounded,
                size: 19,
                color: isDarg ? activeSpec.primaryButtonBg : cs.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tema ve Arayüz Modu Seç (5 DARG Tema)',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                  color: isDarg ? activeSpec.textPrimaryColor : null,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(ctx),
              icon: Icon(
                Icons.close_rounded,
                color: isDarg ? activeSpec.textMutedColor : null,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < AppUiTemplates.all.length; i++) ...[
                  if (i > 0) const SizedBox(height: 9),
                  Builder(
                    builder: (itemCtx) {
                      final spec = AppUiTemplates.all[i];
                      final isSelected = spec.id == currentTemplateId;
                      final accent = spec.id == 'classic' ? cs.primary : spec.primaryButtonBg;
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          onSelect(spec.id);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: isSelected
                                ? accent.withOpacity(0.14)
                                : (isDarg
                                    ? activeSpec.subPanelColor
                                    : cs.surfaceContainerHighest.withOpacity(0.35)),
                            border: Border.all(
                              color: isSelected
                                  ? accent
                                  : (isDarg
                                      ? activeSpec.borderColor
                                      : cs.outlineVariant.withOpacity(0.6)),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: accent.withOpacity(0.16),
                                  border: Border.all(color: accent.withOpacity(0.45)),
                                ),
                                child: Icon(spec.previewIcon, color: accent, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            spec.name,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                              color: isDarg ? activeSpec.textPrimaryColor : null,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: accent,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            spec.badge,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      spec.subtitle,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: isDarg
                                            ? activeSpec.textMutedColor
                                            : Theme.of(itemCtx).textTheme.bodySmall?.color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (isSelected)
                                Icon(Icons.check_circle_rounded, color: accent, size: 22),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
