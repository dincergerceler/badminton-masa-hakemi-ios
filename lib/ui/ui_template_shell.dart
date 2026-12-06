import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'realistic_nav_icons.dart';

enum UiNavLayout {
  classicRail,
  topPills,
  wideSidebar,
  neonSidebar,
  floatingDock,
  floatingIsland,
  championshipTop,
  nordicUnderline,
  compactDarkRail,
  oceanGlassRail,
}

enum NavIconAnimStyle {
  realistic3d,
  pulseGlow,
  orbitRing,
  floatBounce,
  neonAura,
  prismRotate,
}

enum HeaderLogoArrangement {
  leftPair,
  titleFirstThenLogos,
  circularBadges,
  pillShowcase,
  reversedRightLogos,
}

enum ModeSwitchStyle {
  classicAmber,
  neonHud,
  glassPill,
  gradientBanner,
  royalFrame,
  flatModern,
}

enum GroupCardStyle {
  classicList,
  grid2Col,
  neonArena,
  ribbonHeader,
  minimalAccent,
}

enum IntroVisualStyle {
  classicCourt,
  cyberGrid,
  royalSpotlight,
  auroraWaves,
  galaxyStars,
  geometricPrism,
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
  });
}

class AppUiTemplates {
  static String _activeId = 'classic';

  static String get activeId => _activeId;
  static UiTemplateSpec get active => byId(_activeId);

  static void setActiveId(String id) {
    _activeId = all.any((e) => e.id == id) ? id : 'classic';
  }

  static const List<UiTemplateSpec> all = <UiTemplateSpec>[
    // --- 1..10 ---
    UiTemplateSpec(
      id: 'classic',
      name: '1. Klasik Masaüstü',
      subtitle: 'Standart sol ray, 3D gerçekçi ikonlar ve klasik düzen',
      badge: 'Varsayılan',
      layout: UiNavLayout.classicRail,
      iconAnimStyle: NavIconAnimStyle.realistic3d,
      logoArrangement: HeaderLogoArrangement.leftPair,
      modeSwitchStyle: ModeSwitchStyle.classicAmber,
      groupCardStyle: GroupCardStyle.classicList,
      introStyle: IntroVisualStyle.classicCourt,
      fontFamily: null,
      primaryColor: Color(0xFF00695C),
      accentColor: Color(0xFF26A69A),
      headerGradient: [Color(0xFFFFFFFF), Color(0xFFF3F8F7)],
      headerBorderColor: Color(0x3300695C),
      lightHeaderText: false,
      cardRadius: 16,
      previewIcon: Icons.view_sidebar_outlined,
    ),
    UiTemplateSpec(
      id: 'saas_top',
      name: '2. Modern SaaS Üst Sekme',
      subtitle: 'Sol menüsüz, üstte kapsül sekmeler ve 2 sütunlu gruplar',
      badge: 'Üst Menü',
      layout: UiNavLayout.topPills,
      iconAnimStyle: NavIconAnimStyle.floatBounce,
      logoArrangement: HeaderLogoArrangement.pillShowcase,
      modeSwitchStyle: ModeSwitchStyle.glassPill,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.geometricPrism,
      fontFamily: 'Segoe UI',
      primaryColor: Color(0xFF2563EB),
      accentColor: Color(0xFF60A5FA),
      headerGradient: [Color(0xFF1D4ED8), Color(0xFF2563EB), Color(0xFF3B82F6)],
      headerBorderColor: Color(0xFF93C5FD),
      lightHeaderText: true,
      cardRadius: 18,
      previewIcon: Icons.tab_rounded,
    ),
    UiTemplateSpec(
      id: 'executive_sidebar',
      name: '3. Kurumsal Geniş Panel',
      subtitle: '222px geniş sol menü, şerit başlıklı grup kartları',
      badge: 'Geniş Menü',
      layout: UiNavLayout.wideSidebar,
      iconAnimStyle: NavIconAnimStyle.pulseGlow,
      logoArrangement: HeaderLogoArrangement.titleFirstThenLogos,
      modeSwitchStyle: ModeSwitchStyle.flatModern,
      groupCardStyle: GroupCardStyle.ribbonHeader,
      introStyle: IntroVisualStyle.royalSpotlight,
      fontFamily: 'Trebuchet MS',
      primaryColor: Color(0xFF1E3A8A),
      accentColor: Color(0xFF3B82F6),
      headerGradient: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
      headerBorderColor: Color(0xFF60A5FA),
      lightHeaderText: true,
      cardRadius: 14,
      previewIcon: Icons.space_dashboard_rounded,
    ),
    UiTemplateSpec(
      id: 'stadium_neon',
      name: '4. Stadyum Neon (Koyu)',
      subtitle: 'Koyu arena zemini, neon HUD mod seçici ve lazer intro',
      badge: 'Koyu Neon',
      layout: UiNavLayout.neonSidebar,
      iconAnimStyle: NavIconAnimStyle.neonAura,
      logoArrangement: HeaderLogoArrangement.circularBadges,
      modeSwitchStyle: ModeSwitchStyle.neonHud,
      groupCardStyle: GroupCardStyle.neonArena,
      introStyle: IntroVisualStyle.cyberGrid,
      fontFamily: 'Bahnschrift',
      primaryColor: Color(0xFF00E5FF),
      accentColor: Color(0xFF1DE9B6),
      headerGradient: [Color(0xFF060B16), Color(0xFF0B1F33), Color(0xFF061A24)],
      headerBorderColor: Color(0xFF00E5FF),
      lightHeaderText: true,
      darkCanvas: Color(0xFF0B1120),
      forceDark: true,
      cardRadius: 18,
      previewIcon: Icons.bolt_rounded,
    ),
    UiTemplateSpec(
      id: 'macos_dock',
      name: '5. Yüzen Alt Dock',
      subtitle: 'Altta ortalanmış dock, yuvarlak logolar ve 2 sütunlu gruplar',
      badge: 'Alt Dock',
      layout: UiNavLayout.floatingDock,
      iconAnimStyle: NavIconAnimStyle.floatBounce,
      logoArrangement: HeaderLogoArrangement.circularBadges,
      modeSwitchStyle: ModeSwitchStyle.glassPill,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.auroraWaves,
      fontFamily: 'Candara',
      primaryColor: Color(0xFF7C3AED),
      accentColor: Color(0xFFA78BFA),
      headerGradient: [Color(0xFF4C1D95), Color(0xFF6D28D9), Color(0xFF7C3AED)],
      headerBorderColor: Color(0xFFC4B5FD),
      lightHeaderText: true,
      cardRadius: 22,
      previewIcon: Icons.dock_rounded,
    ),
    UiTemplateSpec(
      id: 'bento_island',
      name: '6. Bento Yüzen Ada',
      subtitle: 'Yüzen yuvarlak sol ada ve modern bento kartları',
      badge: 'Bento',
      layout: UiNavLayout.floatingIsland,
      iconAnimStyle: NavIconAnimStyle.orbitRing,
      logoArrangement: HeaderLogoArrangement.pillShowcase,
      modeSwitchStyle: ModeSwitchStyle.gradientBanner,
      groupCardStyle: GroupCardStyle.minimalAccent,
      introStyle: IntroVisualStyle.geometricPrism,
      fontFamily: 'Verdana',
      primaryColor: Color(0xFFEA580C),
      accentColor: Color(0xFFFB923C),
      headerGradient: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
      headerBorderColor: Color(0xFFFB923C),
      lightHeaderText: false,
      cardRadius: 24,
      previewIcon: Icons.grid_view_rounded,
    ),
    UiTemplateSpec(
      id: 'olympic_gold',
      name: '7. Olimpik Altın VIP',
      subtitle: 'Lacivert-altın şampiyona şeridi ve sahne ışıklı intro',
      badge: 'VIP Koyu',
      layout: UiNavLayout.championshipTop,
      iconAnimStyle: NavIconAnimStyle.orbitRing,
      logoArrangement: HeaderLogoArrangement.reversedRightLogos,
      modeSwitchStyle: ModeSwitchStyle.royalFrame,
      groupCardStyle: GroupCardStyle.neonArena,
      introStyle: IntroVisualStyle.royalSpotlight,
      fontFamily: 'Georgia',
      primaryColor: Color(0xFFF59E0B),
      accentColor: Color(0xFFFCD34D),
      headerGradient: [Color(0xFF0B1120), Color(0xFF1E293B), Color(0xFF422006)],
      headerBorderColor: Color(0xFFF59E0B),
      lightHeaderText: true,
      darkCanvas: Color(0xFF0F172A),
      forceDark: true,
      cardRadius: 16,
      previewIcon: Icons.emoji_events_rounded,
    ),
    UiTemplateSpec(
      id: 'nordic_minimal',
      name: '8. Minimalist Nordik',
      subtitle: 'Ferah buz beyazı zemin ve zarif alt çizgili sekmeler',
      badge: 'Minimal',
      layout: UiNavLayout.nordicUnderline,
      iconAnimStyle: NavIconAnimStyle.pulseGlow,
      logoArrangement: HeaderLogoArrangement.titleFirstThenLogos,
      modeSwitchStyle: ModeSwitchStyle.flatModern,
      groupCardStyle: GroupCardStyle.minimalAccent,
      introStyle: IntroVisualStyle.auroraWaves,
      fontFamily: 'Segoe UI',
      primaryColor: Color(0xFF0F766E),
      accentColor: Color(0xFF14B8A6),
      headerGradient: [Color(0xFFFFFFFF), Color(0xFFF0FDFA)],
      headerBorderColor: Color(0xFF14B8A6),
      lightHeaderText: false,
      cardRadius: 12,
      previewIcon: Icons.layers_outlined,
    ),
    UiTemplateSpec(
      id: 'referee_compact',
      name: '9. Hızlı Hakem Şeridi',
      subtitle: 'Koyu ince sol şerit ve şerit başlıklı hızlı gruplar',
      badge: 'Kompakt',
      layout: UiNavLayout.compactDarkRail,
      iconAnimStyle: NavIconAnimStyle.neonAura,
      logoArrangement: HeaderLogoArrangement.leftPair,
      modeSwitchStyle: ModeSwitchStyle.gradientBanner,
      groupCardStyle: GroupCardStyle.ribbonHeader,
      introStyle: IntroVisualStyle.cyberGrid,
      fontFamily: 'Tahoma',
      primaryColor: Color(0xFFDC2626),
      accentColor: Color(0xFFF87171),
      headerGradient: [Color(0xFF18181B), Color(0xFF27272A), Color(0xFF450A0A)],
      headerBorderColor: Color(0xFFEF4444),
      lightHeaderText: true,
      cardRadius: 14,
      previewIcon: Icons.speed_rounded,
    ),
    UiTemplateSpec(
      id: 'ocean_glass',
      name: '10. Okyanus Cam (Aero)',
      subtitle: 'Okyanus gradyanlı zemin ve yarı saydam cam menü',
      badge: 'Cam Efekt',
      layout: UiNavLayout.oceanGlassRail,
      iconAnimStyle: NavIconAnimStyle.prismRotate,
      logoArrangement: HeaderLogoArrangement.pillShowcase,
      modeSwitchStyle: ModeSwitchStyle.glassPill,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.auroraWaves,
      fontFamily: 'Candara',
      primaryColor: Color(0xFF0284C7),
      accentColor: Color(0xFF38BDF8),
      headerGradient: [Color(0xFF0369A1), Color(0xFF0284C7), Color(0xFF0EA5E9)],
      headerBorderColor: Color(0xFF7DD3FC),
      lightHeaderText: true,
      cardRadius: 20,
      previewIcon: Icons.water_drop_rounded,
    ),

    // --- 11..20 ---
    UiTemplateSpec(
      id: 'cyberpunk_hud',
      name: '11. Siberpunk 2077 HUD',
      subtitle: 'Mor-pembe lazer üst bar, Consolas font ve siber gruplar',
      badge: 'Siber HUD',
      layout: UiNavLayout.neonSidebar,
      iconAnimStyle: NavIconAnimStyle.neonAura,
      logoArrangement: HeaderLogoArrangement.reversedRightLogos,
      modeSwitchStyle: ModeSwitchStyle.neonHud,
      groupCardStyle: GroupCardStyle.neonArena,
      introStyle: IntroVisualStyle.cyberGrid,
      fontFamily: 'Consolas',
      primaryColor: Color(0xFFFF2E93),
      accentColor: Color(0xFF00F0FF),
      headerGradient: [Color(0xFF120624), Color(0xFF2D0A4E), Color(0xFF0D213A)],
      headerBorderColor: Color(0xFFFF2E93),
      lightHeaderText: true,
      darkCanvas: Color(0xFF090514),
      forceDark: true,
      cardRadius: 16,
      previewIcon: Icons.memory_rounded,
    ),
    UiTemplateSpec(
      id: 'emerald_royal',
      name: '12. Zümrüt Kraliyet VIP',
      subtitle: 'Derin zümrüt-altın üst bar, Cambria font ve kraliyet modu',
      badge: 'Kraliyet',
      layout: UiNavLayout.wideSidebar,
      iconAnimStyle: NavIconAnimStyle.orbitRing,
      logoArrangement: HeaderLogoArrangement.circularBadges,
      modeSwitchStyle: ModeSwitchStyle.royalFrame,
      groupCardStyle: GroupCardStyle.ribbonHeader,
      introStyle: IntroVisualStyle.royalSpotlight,
      fontFamily: 'Cambria',
      primaryColor: Color(0xFF047857),
      accentColor: Color(0xFFD97706),
      headerGradient: [Color(0xFF022C22), Color(0xFF065F46), Color(0xFF047857)],
      headerBorderColor: Color(0xFFF59E0B),
      lightHeaderText: true,
      cardRadius: 16,
      previewIcon: Icons.diamond_rounded,
    ),
    UiTemplateSpec(
      id: 'sunset_aurora',
      name: '13. Gün Batımı Aurora',
      subtitle: 'Mercan-mor gün batımı şerit ve 2 sütunlu gruplar',
      badge: 'Aurora',
      layout: UiNavLayout.topPills,
      iconAnimStyle: NavIconAnimStyle.prismRotate,
      logoArrangement: HeaderLogoArrangement.titleFirstThenLogos,
      modeSwitchStyle: ModeSwitchStyle.gradientBanner,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.auroraWaves,
      fontFamily: 'Trebuchet MS',
      primaryColor: Color(0xFFE11D48),
      accentColor: Color(0xFFF97316),
      headerGradient: [Color(0xFF9F1239), Color(0xFFE11D48), Color(0xFFEA580C)],
      headerBorderColor: Color(0xFFFDBA74),
      lightHeaderText: true,
      cardRadius: 20,
      previewIcon: Icons.wb_twilight_rounded,
    ),
    UiTemplateSpec(
      id: 'cosmos_galaxy',
      name: '14. Uzay Galaksi (Kozmos)',
      subtitle: 'Derin uzay üst şeridi, yıldızlı intro ve yüzen alt dock',
      badge: 'Kozmos',
      layout: UiNavLayout.floatingDock,
      iconAnimStyle: NavIconAnimStyle.orbitRing,
      logoArrangement: HeaderLogoArrangement.pillShowcase,
      modeSwitchStyle: ModeSwitchStyle.neonHud,
      groupCardStyle: GroupCardStyle.neonArena,
      introStyle: IntroVisualStyle.galaxyStars,
      fontFamily: 'Bahnschrift',
      primaryColor: Color(0xFF8B5CF6),
      accentColor: Color(0xFF38BDF8),
      headerGradient: [Color(0xFF09091A), Color(0xFF1E1B4B), Color(0xFF312E81)],
      headerBorderColor: Color(0xFFA78BFA),
      lightHeaderText: true,
      darkCanvas: Color(0xFF070714),
      forceDark: true,
      cardRadius: 22,
      previewIcon: Icons.auto_awesome_rounded,
    ),
    UiTemplateSpec(
      id: 'bwf_crimson',
      name: '15. BWF Şampiyon Kırmızı',
      subtitle: 'Turnuva kırmızısı-antrasit şampiyona barı ve 2 sütun gruplar',
      badge: 'BWF Pro',
      layout: UiNavLayout.championshipTop,
      iconAnimStyle: NavIconAnimStyle.pulseGlow,
      logoArrangement: HeaderLogoArrangement.reversedRightLogos,
      modeSwitchStyle: ModeSwitchStyle.gradientBanner,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.geometricPrism,
      fontFamily: 'Franklin Gothic Medium',
      primaryColor: Color(0xFFEF4444),
      accentColor: Color(0xFFFBBF24),
      headerGradient: [Color(0xFF1F1F23), Color(0xFF7F1D1D), Color(0xFFB91C1C)],
      headerBorderColor: Color(0xFFFBBF24),
      lightHeaderText: true,
      darkCanvas: Color(0xFF121216),
      forceDark: true,
      cardRadius: 15,
      previewIcon: Icons.local_fire_department_rounded,
    ),
    UiTemplateSpec(
      id: 'pastel_macaron',
      name: '16. Pastel Macaron (Canlı)',
      subtitle: 'Her sekmesi ayrı renkte, zıplayan yüzen ada',
      badge: 'Renkli',
      layout: UiNavLayout.floatingIsland,
      iconAnimStyle: NavIconAnimStyle.floatBounce,
      logoArrangement: HeaderLogoArrangement.circularBadges,
      modeSwitchStyle: ModeSwitchStyle.glassPill,
      groupCardStyle: GroupCardStyle.minimalAccent,
      introStyle: IntroVisualStyle.auroraWaves,
      fontFamily: 'Candara',
      primaryColor: Color(0xFFEC4899),
      accentColor: Color(0xFF8B5CF6),
      headerGradient: [Color(0xFFFDF2F8), Color(0xFFF5F3FF), Color(0xFFECFEFF)],
      headerBorderColor: Color(0xFFF472B6),
      lightHeaderText: false,
      cardRadius: 24,
      previewIcon: Icons.palette_rounded,
    ),
    UiTemplateSpec(
      id: 'carbon_esports',
      name: '17. Karbon Fiber Espor',
      subtitle: 'Mat karbon siyahı, fosforlu lime ve neon arena grupları',
      badge: 'Espor',
      layout: UiNavLayout.compactDarkRail,
      iconAnimStyle: NavIconAnimStyle.neonAura,
      logoArrangement: HeaderLogoArrangement.titleFirstThenLogos,
      modeSwitchStyle: ModeSwitchStyle.neonHud,
      groupCardStyle: GroupCardStyle.neonArena,
      introStyle: IntroVisualStyle.cyberGrid,
      fontFamily: 'Consolas',
      primaryColor: Color(0xFF84CC16),
      accentColor: Color(0xFF22D3EE),
      headerGradient: [Color(0xFF0A0A0C), Color(0xFF18181B), Color(0xFF1A2E05)],
      headerBorderColor: Color(0xFF84CC16),
      lightHeaderText: true,
      darkCanvas: Color(0xFF0B0C0E),
      forceDark: true,
      cardRadius: 12,
      previewIcon: Icons.sports_esports_rounded,
    ),
    UiTemplateSpec(
      id: 'marble_copper',
      name: '18. Lüks Mermer & Bakır',
      subtitle: 'Fildişi zemin, bakır üst bar, Georgia font ve şerit gruplar',
      badge: 'Lüks',
      layout: UiNavLayout.nordicUnderline,
      iconAnimStyle: NavIconAnimStyle.orbitRing,
      logoArrangement: HeaderLogoArrangement.circularBadges,
      modeSwitchStyle: ModeSwitchStyle.royalFrame,
      groupCardStyle: GroupCardStyle.ribbonHeader,
      introStyle: IntroVisualStyle.royalSpotlight,
      fontFamily: 'Georgia',
      primaryColor: Color(0xFFB45309),
      accentColor: Color(0xFFD97706),
      headerGradient: [Color(0xFF451A03), Color(0xFF78350F), Color(0xFF92400E)],
      headerBorderColor: Color(0xFFF59E0B),
      lightHeaderText: true,
      cardRadius: 14,
      previewIcon: Icons.architecture_rounded,
    ),
    UiTemplateSpec(
      id: 'northern_lights',
      name: '19. Kuzey Işıkları (Gece)',
      subtitle: 'Zümrüt-mor kuzey ışıkları üst bar ve gece cam menü',
      badge: 'Kuzey Işığı',
      layout: UiNavLayout.oceanGlassRail,
      iconAnimStyle: NavIconAnimStyle.prismRotate,
      logoArrangement: HeaderLogoArrangement.pillShowcase,
      modeSwitchStyle: ModeSwitchStyle.glassPill,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.auroraWaves,
      fontFamily: 'Trebuchet MS',
      primaryColor: Color(0xFF10B981),
      accentColor: Color(0xFF8B5CF6),
      headerGradient: [Color(0xFF064E3B), Color(0xFF0F766E), Color(0xFF4C1D95)],
      headerBorderColor: Color(0xFF34D399),
      lightHeaderText: true,
      darkCanvas: Color(0xFF071318),
      forceDark: true,
      cardRadius: 20,
      previewIcon: Icons.nights_stay_rounded,
    ),
    UiTemplateSpec(
      id: 'rainbow_prism',
      name: '20. Gökkuşağı Prizma Ultra',
      subtitle: '4 renkli prizma üst şerit ve dönen renkli alt dock',
      badge: 'Ultra',
      layout: UiNavLayout.floatingDock,
      iconAnimStyle: NavIconAnimStyle.prismRotate,
      logoArrangement: HeaderLogoArrangement.reversedRightLogos,
      modeSwitchStyle: ModeSwitchStyle.gradientBanner,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.geometricPrism,
      fontFamily: 'Verdana',
      primaryColor: Color(0xFF06B6D4),
      accentColor: Color(0xFFF43F5E),
      headerGradient: [
        Color(0xFF4F46E5),
        Color(0xFF0EA5E9),
        Color(0xFF10B981),
        Color(0xFFF59E0B),
      ],
      headerBorderColor: Color(0xFFFFFFFF),
      lightHeaderText: true,
      cardRadius: 22,
      previewIcon: Icons.flare_rounded,
    ),

    // --- YENI 10 A'DAN Z'YE TAM DONUSUM SABLONU (21..30) ---
    UiTemplateSpec(
      id: 'ottoman_gold',
      name: '21. Osmanlı Altın Tuğra',
      subtitle: 'Georgia font, bordo-altın üst bar, sağda madalyon logolar, 2 sütun',
      badge: 'A-Z Özel',
      layout: UiNavLayout.wideSidebar,
      iconAnimStyle: NavIconAnimStyle.orbitRing,
      logoArrangement: HeaderLogoArrangement.reversedRightLogos,
      modeSwitchStyle: ModeSwitchStyle.royalFrame,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.royalSpotlight,
      fontFamily: 'Georgia',
      primaryColor: Color(0xFF991B1B),
      accentColor: Color(0xFFEAB308),
      headerGradient: [Color(0xFF450A0A), Color(0xFF7F1D1D), Color(0xFF92400E)],
      headerBorderColor: Color(0xFFFACC15),
      lightHeaderText: true,
      cardRadius: 16,
      previewIcon: Icons.auto_stories_rounded,
    ),
    UiTemplateSpec(
      id: 'matrix_terminal',
      name: '22. Matrix Terminal Pro',
      subtitle: 'Consolas yazılım fontu, fosfor yeşil HUD, lazer ızgara intro',
      badge: 'A-Z Siber',
      layout: UiNavLayout.neonSidebar,
      iconAnimStyle: NavIconAnimStyle.neonAura,
      logoArrangement: HeaderLogoArrangement.titleFirstThenLogos,
      modeSwitchStyle: ModeSwitchStyle.neonHud,
      groupCardStyle: GroupCardStyle.neonArena,
      introStyle: IntroVisualStyle.cyberGrid,
      fontFamily: 'Consolas',
      primaryColor: Color(0xFF22C55E),
      accentColor: Color(0xFF4ADE80),
      headerGradient: [Color(0xFF020804), Color(0xFF052E16), Color(0xFF021208)],
      headerBorderColor: Color(0xFF22C55E),
      lightHeaderText: true,
      darkCanvas: Color(0xFF030A05),
      forceDark: true,
      cardRadius: 10,
      previewIcon: Icons.terminal_rounded,
    ),
    UiTemplateSpec(
      id: 'tokyo_sakura',
      name: '23. Tokyo Kiraz Çiçeği',
      subtitle: 'Candara font, sakura üst bar, madalyon logolar ve 2 sütun gruplar',
      badge: 'A-Z Bahar',
      layout: UiNavLayout.floatingIsland,
      iconAnimStyle: NavIconAnimStyle.floatBounce,
      logoArrangement: HeaderLogoArrangement.circularBadges,
      modeSwitchStyle: ModeSwitchStyle.glassPill,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.auroraWaves,
      fontFamily: 'Candara',
      primaryColor: Color(0xFFDB2777),
      accentColor: Color(0xFFF472B6),
      headerGradient: [Color(0xFFBE185D), Color(0xFFEC4899), Color(0xFFF9A8D4)],
      headerBorderColor: Color(0xFFFBCFE8),
      lightHeaderText: true,
      cardRadius: 24,
      previewIcon: Icons.local_florist_rounded,
    ),
    UiTemplateSpec(
      id: 'f1_racing_grid',
      name: '24. Formula 1 Yarış Pisti',
      subtitle: 'Bahnschrift sportif font, vitrin logolar, şerit başlıklı gruplar',
      badge: 'A-Z Hız',
      layout: UiNavLayout.championshipTop,
      iconAnimStyle: NavIconAnimStyle.prismRotate,
      logoArrangement: HeaderLogoArrangement.pillShowcase,
      modeSwitchStyle: ModeSwitchStyle.gradientBanner,
      groupCardStyle: GroupCardStyle.ribbonHeader,
      introStyle: IntroVisualStyle.geometricPrism,
      fontFamily: 'Bahnschrift',
      primaryColor: Color(0xFFE11D48),
      accentColor: Color(0xFF38BDF8),
      headerGradient: [Color(0xFF09090B), Color(0xFF27272A), Color(0xFF9F1239)],
      headerBorderColor: Color(0xFFFB7185),
      lightHeaderText: true,
      darkCanvas: Color(0xFF0C0C0F),
      forceDark: true,
      cardRadius: 14,
      previewIcon: Icons.flag_rounded,
    ),
    UiTemplateSpec(
      id: 'midnight_sapphire',
      name: '25. Derin Safir Gece',
      subtitle: 'Trebuchet MS font, yıldızlı galaksi intro ve 2 sütun gece grupları',
      badge: 'A-Z Gece',
      layout: UiNavLayout.oceanGlassRail,
      iconAnimStyle: NavIconAnimStyle.orbitRing,
      logoArrangement: HeaderLogoArrangement.reversedRightLogos,
      modeSwitchStyle: ModeSwitchStyle.glassPill,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.galaxyStars,
      fontFamily: 'Trebuchet MS',
      primaryColor: Color(0xFF38BDF8),
      accentColor: Color(0xFF818CF8),
      headerGradient: [Color(0xFF020617), Color(0xFF0F172A), Color(0xFF1E3A8A)],
      headerBorderColor: Color(0xFF38BDF8),
      lightHeaderText: true,
      darkCanvas: Color(0xFF040B1A),
      forceDark: true,
      cardRadius: 20,
      previewIcon: Icons.star_rounded,
    ),
    UiTemplateSpec(
      id: 'tropical_coral',
      name: '26. Tropikal Mercan Stadyum',
      subtitle: 'Verdana font, turkuaz-mercan üst bar ve şeritli grup kartları',
      badge: 'A-Z Canlı',
      layout: UiNavLayout.topPills,
      iconAnimStyle: NavIconAnimStyle.floatBounce,
      logoArrangement: HeaderLogoArrangement.pillShowcase,
      modeSwitchStyle: ModeSwitchStyle.gradientBanner,
      groupCardStyle: GroupCardStyle.ribbonHeader,
      introStyle: IntroVisualStyle.auroraWaves,
      fontFamily: 'Verdana',
      primaryColor: Color(0xFF0D9488),
      accentColor: Color(0xFFFF6B6B),
      headerGradient: [Color(0xFF0F766E), Color(0xFF14B8A6), Color(0xFFF97316)],
      headerBorderColor: Color(0xFFFED7AA),
      lightHeaderText: true,
      cardRadius: 20,
      previewIcon: Icons.beach_access_rounded,
    ),
    UiTemplateSpec(
      id: 'arctic_glacier',
      name: '27. Kutup Buzulu (Arctic)',
      subtitle: 'Segoe UI kristal ferahlık, sağda logolar, minimal çizgili gruplar',
      badge: 'A-Z Kristal',
      layout: UiNavLayout.nordicUnderline,
      iconAnimStyle: NavIconAnimStyle.prismRotate,
      logoArrangement: HeaderLogoArrangement.reversedRightLogos,
      modeSwitchStyle: ModeSwitchStyle.flatModern,
      groupCardStyle: GroupCardStyle.minimalAccent,
      introStyle: IntroVisualStyle.geometricPrism,
      fontFamily: 'Segoe UI',
      primaryColor: Color(0xFF0369A1),
      accentColor: Color(0xFF06B6D4),
      headerGradient: [Color(0xFFE0F2FE), Color(0xFFBAE6FD), Color(0xFFF0F9FF)],
      headerBorderColor: Color(0xFF0284C7),
      lightHeaderText: false,
      cardRadius: 14,
      previewIcon: Icons.ac_unit_rounded,
    ),
    UiTemplateSpec(
      id: 'volcanic_lava',
      name: '28. Volkanik Lav Arena',
      subtitle: 'Franklin Gothic güçlü font, alev turuncusu HUD ve neon gruplar',
      badge: 'A-Z Alev',
      layout: UiNavLayout.compactDarkRail,
      iconAnimStyle: NavIconAnimStyle.pulseGlow,
      logoArrangement: HeaderLogoArrangement.circularBadges,
      modeSwitchStyle: ModeSwitchStyle.neonHud,
      groupCardStyle: GroupCardStyle.neonArena,
      introStyle: IntroVisualStyle.cyberGrid,
      fontFamily: 'Franklin Gothic Medium',
      primaryColor: Color(0xFFF97316),
      accentColor: Color(0xFFEF4444),
      headerGradient: [Color(0xFF1C0A00), Color(0xFF7C2D12), Color(0xFF9A3412)],
      headerBorderColor: Color(0xFFFB923C),
      lightHeaderText: true,
      darkCanvas: Color(0xFF110804),
      forceDark: true,
      cardRadius: 14,
      previewIcon: Icons.whatshot_rounded,
    ),
    UiTemplateSpec(
      id: 'oxford_academy',
      name: '29. Akademi Klasik (Oxford)',
      subtitle: 'Cambria akademik font, kraliyet mod seçici ve 2 sütun gruplar',
      badge: 'A-Z Prestij',
      layout: UiNavLayout.wideSidebar,
      iconAnimStyle: NavIconAnimStyle.orbitRing,
      logoArrangement: HeaderLogoArrangement.titleFirstThenLogos,
      modeSwitchStyle: ModeSwitchStyle.royalFrame,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.royalSpotlight,
      fontFamily: 'Cambria',
      primaryColor: Color(0xFF1E40AF),
      accentColor: Color(0xFFD97706),
      headerGradient: [Color(0xFF172554), Color(0xFF1E3A8A), Color(0xFF1E40AF)],
      headerBorderColor: Color(0xFFFBBF24),
      lightHeaderText: true,
      cardRadius: 12,
      previewIcon: Icons.school_rounded,
    ),
    UiTemplateSpec(
      id: 'quantum_hologram',
      name: '30. Hologram Kuantum X',
      subtitle: 'Bahnschrift font, 3 renkli hologram bar, galaksi intro ve alt dock',
      badge: 'A-Z Kuantum',
      layout: UiNavLayout.floatingDock,
      iconAnimStyle: NavIconAnimStyle.prismRotate,
      logoArrangement: HeaderLogoArrangement.pillShowcase,
      modeSwitchStyle: ModeSwitchStyle.neonHud,
      groupCardStyle: GroupCardStyle.grid2Col,
      introStyle: IntroVisualStyle.galaxyStars,
      fontFamily: 'Bahnschrift',
      primaryColor: Color(0xFFD946EF),
      accentColor: Color(0xFF22D3EE),
      headerGradient: [Color(0xFF2E1065), Color(0xFF701A75), Color(0xFF0E7490)],
      headerBorderColor: Color(0xFF67E8F9),
      lightHeaderText: true,
      darkCanvas: Color(0xFF0A0618),
      forceDark: true,
      cardRadius: 22,
      previewIcon: Icons.blur_on_rounded,
    ),
  ];

  static UiTemplateSpec byId(String id) {
    return all.firstWhere((e) => e.id == id, orElse: () => all.first);
  }

  static (Color, Color) tabColorsFor(int index, UiTemplateSpec spec) {
    switch (index) {
      case 0:
        return (const Color(0xFFF59E0B), const Color(0xFFEA580C));
      case 1:
        return (const Color(0xFF3B82F6), const Color(0xFF6366F1));
      case 2:
        return (const Color(0xFFF43F5E), const Color(0xFFEC4899));
      case 3:
        return (const Color(0xFF10B981), const Color(0xFF06B6D4));
      default:
        return (const Color(0xFF8B5CF6), const Color(0xFFA855F7));
    }
  }

  static ThemeData applyToTheme(ThemeData base, UiTemplateSpec spec) {
    setActiveId(spec.id);
    if (spec.id == 'classic') return base;

    final bool isDark = spec.forceDark || base.brightness == Brightness.dark;
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: spec.primaryColor,
      secondary: spec.accentColor,
      brightness: brightness,
    );

    final scaffoldBg = isDark
        ? (spec.darkCanvas ?? const Color(0xFF0F172A))
        : (spec.id == 'marble_copper' || spec.id == 'ottoman_gold'
            ? const Color(0xFFFAF8F5)
            : (spec.id == 'tokyo_sakura' || spec.id == 'pastel_macaron'
                ? const Color(0xFFFDF5F9)
                : (spec.id == 'arctic_glacier'
                    ? const Color(0xFFF2F9FD)
                    : (spec.layout == UiNavLayout.floatingIsland
                        ? const Color(0xFFF4F1EC)
                        : (spec.layout == UiNavLayout.nordicUnderline
                            ? const Color(0xFFF8FAFC)
                            : (spec.layout == UiNavLayout.oceanGlassRail
                                ? const Color(0xFFEFF8FF)
                                : const Color(0xFFF5F7FB)))))));

    final cardBg = isDark
        ? Color.alphaBlend(spec.primaryColor.withOpacity(0.07), const Color(0xFF141E30))
        : Colors.white;

    final themedText = spec.fontFamily != null
        ? base.textTheme.apply(
            fontFamily: spec.fontFamily,
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          )
        : base.textTheme.apply(
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          );

    return base.copyWith(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: themedText,
      primaryTextTheme: themedText,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        foregroundColor: spec.lightHeaderText ? Colors.white : scheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: isDark ? 2.5 : 1.0,
        shadowColor: spec.primaryColor.withOpacity(isDark ? 0.28 : 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(spec.cardRadius),
          side: BorderSide(
            color: isDark
                ? spec.primaryColor.withOpacity(0.28)
                : scheme.outlineVariant.withOpacity(0.55),
            width: isDark ? 1.15 : 1,
          ),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: isDark
            ? const Color(0xFF0F172A).withOpacity(0.68)
            : scaffoldBg.withOpacity(0.65),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(spec.cardRadius * 0.72),
          borderSide: BorderSide(color: scheme.outlineVariant.withOpacity(0.7)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(spec.cardRadius * 0.72),
          borderSide: BorderSide(color: scheme.outlineVariant.withOpacity(0.6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(spec.cardRadius * 0.72),
          borderSide: BorderSide(color: spec.primaryColor, width: 1.7),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: spec.primaryColor,
          foregroundColor: isDark && spec.primaryColor.computeLuminance() > 0.55
              ? Colors.black
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(spec.cardRadius * 0.75),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(spec.cardRadius * 0.75),
          ),
          side: BorderSide(color: spec.primaryColor.withOpacity(0.45)),
        ),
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
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: spec.headerGradient,
        ),
        border: Border(
          bottom: BorderSide(
            color: spec.headerBorderColor.withOpacity(0.88),
            width: spec.forceDark ? 2.0 : 1.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: spec.headerBorderColor.withOpacity(spec.forceDark ? 0.35 : 0.16),
            blurRadius: spec.forceDark ? 14 : 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: IgnorePointer(
              child: Container(
                width: 145,
                height: 145,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      spec.accentColor.withOpacity(spec.lightHeaderText ? 0.25 : 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 120,
            bottom: -40,
            child: IgnorePointer(
              child: Container(
                width: 165,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      spec.primaryColor.withOpacity(spec.lightHeaderText ? 0.22 : 0.10),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData modernNavIconFor(int index, {required bool selected, required UiNavLayout layout}) {
  switch (index) {
    case 0:
      if (layout == UiNavLayout.nordicUnderline) {
        return selected ? Icons.emoji_events_rounded : Icons.emoji_events_outlined;
      }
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

class AnimatedTemplateNavIcon extends StatefulWidget {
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
  State<AnimatedTemplateNavIcon> createState() => _AnimatedTemplateNavIconState();
}

class _AnimatedTemplateNavIconState extends State<AnimatedTemplateNavIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 2200 + widget.index * 180),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.spec.iconAnimStyle == NavIconAnimStyle.realistic3d) {
      return RealisticNavIcon(
        index: widget.index,
        selected: widget.selected,
        size: widget.size,
      );
    }

    final (c1, c2) = AppUiTemplates.tabColorsFor(widget.index, widget.spec);
    final iconData = modernNavIconFor(
      widget.index,
      selected: widget.selected,
      layout: widget.spec.layout,
    );
    final s = widget.size;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value;
        final wave = math.sin(t * 2 * math.pi);
        final pulse = 0.5 + 0.5 * wave;

        switch (widget.spec.iconAnimStyle) {
          case NavIconAnimStyle.pulseGlow:
            final scale = widget.selected ? (1.02 + 0.08 * pulse) : (0.96 + 0.03 * pulse);
            return Transform.scale(
              scale: scale,
              child: Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(s * 0.34),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: widget.selected
                        ? [c1, c2]
                        : [c1.withOpacity(0.22), c2.withOpacity(0.14)],
                  ),
                  boxShadow: widget.selected
                      ? [
                          BoxShadow(
                            color: c1.withOpacity(0.35 + 0.25 * pulse),
                            blurRadius: 8 + 4 * pulse,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  iconData,
                  size: s * 0.58,
                  color: widget.selected ? Colors.white : c1,
                ),
              ),
            );

          case NavIconAnimStyle.orbitRing:
            return SizedBox(
              width: s + 4,
              height: s + 4,
              child: CustomPaint(
                painter: _OrbitRingPainter(
                  phase: t,
                  color: c1,
                  active: widget.selected,
                ),
                child: Center(
                  child: Container(
                    width: s * 0.82,
                    height: s * 0.82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: widget.selected
                            ? [c1, c2]
                            : [c1.withOpacity(0.18), c2.withOpacity(0.12)],
                      ),
                    ),
                    child: Icon(
                      iconData,
                      size: s * 0.48,
                      color: widget.selected ? Colors.white : c1,
                    ),
                  ),
                ),
              ),
            );

          case NavIconAnimStyle.floatBounce:
            final dy = widget.selected ? -2.2 * pulse : -0.7 * pulse;
            final rot = widget.selected ? 0.07 * wave : 0.02 * wave;
            return Transform.translate(
              offset: Offset(0, dy),
              child: Transform.rotate(
                angle: rot,
                child: Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [c1, c2],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: c1.withOpacity(widget.selected ? 0.48 : 0.22),
                        blurRadius: widget.selected ? 10 : 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(iconData, size: s * 0.56, color: Colors.white),
                ),
              ),
            );

          case NavIconAnimStyle.neonAura:
            final glow = widget.selected ? (10.0 + 7.0 * pulse) : 3.0;
            return Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(s * 0.30),
                color: widget.selected ? c1.withOpacity(0.24) : c1.withOpacity(0.08),
                border: Border.all(
                  color: widget.selected ? c1 : c1.withOpacity(0.45),
                  width: widget.selected ? 1.6 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: c1.withOpacity(widget.selected ? 0.65 : 0.20),
                    blurRadius: glow,
                  ),
                ],
              ),
              child: Icon(
                iconData,
                size: s * 0.58,
                color: widget.selected ? Colors.white : c1,
              ),
            );

          case NavIconAnimStyle.prismRotate:
            return Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(s * 0.36),
                gradient: SweepGradient(
                  transform: GradientRotation(t * 2 * math.pi),
                  colors: [c1, c2, widget.spec.accentColor, c1],
                ),
                boxShadow: widget.selected
                    ? [
                        BoxShadow(
                          color: c2.withOpacity(0.45),
                          blurRadius: 9,
                        ),
                      ]
                    : null,
              ),
              padding: const EdgeInsets.all(2),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(s * 0.30),
                  color: widget.selected
                      ? c1.withOpacity(0.88)
                      : (widget.spec.forceDark
                          ? const Color(0xFF0F172A)
                          : Colors.white.withOpacity(0.92)),
                ),
                child: Icon(
                  iconData,
                  size: s * 0.54,
                  color: widget.selected ? Colors.white : c1,
                ),
              ),
            );

          case NavIconAnimStyle.realistic3d:
            return RealisticNavIcon(index: widget.index, selected: widget.selected, size: s);
        }
      },
    );
  }
}

class _OrbitRingPainter extends CustomPainter {
  final double phase;
  final Color color;
  final bool active;

  _OrbitRingPainter({required this.phase, required this.color, required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(phase * 2 * math.pi);
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.drawArc(
      rect,
      0,
      math.pi * (active ? 1.35 : 0.75),
      false,
      Paint()
        ..shader = SweepGradient(
          colors: [color.withOpacity(0.0), color.withOpacity(active ? 0.95 : 0.45)],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.0 : 1.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrbitRingPainter old) =>
      old.phase != phase || old.color != color || old.active != active;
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

    switch (spec.layout) {
      case UiNavLayout.classicRail:
        return _buildClassicRail(context);
      case UiNavLayout.topPills:
        return _buildTopPills(context, championship: false);
      case UiNavLayout.championshipTop:
        return _buildTopPills(context, championship: true);
      case UiNavLayout.nordicUnderline:
        return _buildNordicUnderline(context);
      case UiNavLayout.wideSidebar:
        return _buildWideSidebar(context, neon: false);
      case UiNavLayout.neonSidebar:
        return _buildWideSidebar(context, neon: true);
      case UiNavLayout.floatingDock:
        return _buildFloatingDock(context);
      case UiNavLayout.floatingIsland:
        return _buildFloatingIsland(context);
      case UiNavLayout.compactDarkRail:
        return _buildCompactDarkRail(context);
      case UiNavLayout.oceanGlassRail:
        return _buildOceanGlassRail(context);
    }
  }

  Widget _buildClassicRail(BuildContext context) {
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

  Widget _buildTopPills(BuildContext context, {required bool championship}) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            gradient: championship
                ? LinearGradient(
                    colors: [
                      spec.darkCanvas ?? const Color(0xFF0F172A),
                      spec.primaryColor.withOpacity(0.22),
                      spec.darkCanvas ?? const Color(0xFF0F172A),
                    ],
                  )
                : null,
            color: championship
                ? null
                : (isDark ? const Color(0xFF111827) : Colors.white),
            border: Border(
              bottom: BorderSide(
                color: championship
                    ? spec.primaryColor.withOpacity(0.55)
                    : cs.outlineVariant.withOpacity(0.45),
                width: championship ? 1.5 : 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (int i = 0; i < navLabels.length; i++) ...[
                        _TopPillTab(
                          index: i,
                          label: navLabels[i],
                          spec: spec,
                          selected: navIndex == i,
                          championship: championship,
                          onTap: () => onSelectNav(i),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(height: 36, child: FittedBox(child: developerBadge)),
            ],
          ),
        ),
        Expanded(child: ClipRect(child: content)),
      ],
    );
  }

  Widget _buildNordicUnderline(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
            ),
          ),
          child: Row(
            children: [
              for (int i = 0; i < navLabels.length; i++)
                InkWell(
                  onTap: () => onSelectNav(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: navIndex == i ? spec.primaryColor : Colors.transparent,
                          width: 2.8,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedTemplateNavIcon(
                          index: i,
                          selected: navIndex == i,
                          spec: spec,
                          size: 26,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          navLabels[i],
                          style: TextStyle(
                            fontFamily: spec.fontFamily,
                            fontSize: 13,
                            fontWeight: navIndex == i ? FontWeight.w800 : FontWeight.w600,
                            color: navIndex == i ? spec.primaryColor : cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const Spacer(),
              SizedBox(height: 34, child: FittedBox(child: developerBadge)),
            ],
          ),
        ),
        Expanded(child: ClipRect(child: content)),
      ],
    );
  }

  Widget _buildWideSidebar(BuildContext context, {required bool neon}) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 222,
          decoration: BoxDecoration(
            color: neon
                ? (spec.darkCanvas ?? const Color(0xFF0D1526))
                : (isDark ? const Color(0xFF111827) : Colors.white),
            border: Border(
              right: BorderSide(
                color: neon
                    ? spec.primaryColor.withOpacity(0.38)
                    : cs.outlineVariant.withOpacity(0.45),
                width: neon ? 1.4 : 1,
              ),
            ),
          ),
          child: Column(
            children: [
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(spec.previewIcon, size: 18, color: spec.primaryColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        neon ? spec.badge.toUpperCase() : 'YÖNETİM PANELİ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: spec.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1,
                          color: spec.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              for (int i = 0; i < navLabels.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelectNav(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: navIndex == i
                            ? spec.primaryColor.withOpacity(neon ? 0.18 : 0.10)
                            : Colors.transparent,
                        border: Border.all(
                          color: navIndex == i
                              ? spec.primaryColor.withOpacity(neon ? 0.85 : 0.35)
                              : Colors.transparent,
                        ),
                        boxShadow: (neon && navIndex == i)
                            ? [
                                BoxShadow(
                                  color: spec.primaryColor.withOpacity(0.26),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          AnimatedTemplateNavIcon(
                            index: i,
                            selected: navIndex == i,
                            spec: spec,
                            size: 28,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              navLabels[i],
                              style: TextStyle(
                                fontFamily: spec.fontFamily,
                                fontSize: 13,
                                fontWeight: navIndex == i ? FontWeight.w800 : FontWeight.w600,
                                color: navIndex == i ? spec.primaryColor : cs.onSurface,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (navIndex == i)
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: spec.primaryColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(12),
                child: developerBadge,
              ),
            ],
          ),
        ),
        Expanded(child: ClipRect(child: content)),
      ],
    );
  }

  Widget _buildFloatingDock(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          bottom: 78,
          child: ClipRect(child: content),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: (isDark ? const Color(0xFF141B2D) : Colors.white).withOpacity(0.95),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: spec.primaryColor.withOpacity(0.35), width: 1.3),
                boxShadow: [
                  BoxShadow(
                    color: spec.primaryColor.withOpacity(0.24),
                    blurRadius: 22,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < navLabels.length; i++) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => onSelectNav(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          color: navIndex == i
                              ? spec.primaryColor.withOpacity(0.16)
                              : Colors.transparent,
                          border: Border.all(
                            color: navIndex == i
                                ? spec.primaryColor.withOpacity(0.6)
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedTemplateNavIcon(
                              index: i,
                              selected: navIndex == i,
                              spec: spec,
                              size: 27,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              navLabels[i],
                              style: TextStyle(
                                fontFamily: spec.fontFamily,
                                fontSize: 12.5,
                                fontWeight: navIndex == i ? FontWeight.w800 : FontWeight.w600,
                                color: navIndex == i ? spec.primaryColor : cs.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (i < navLabels.length - 1) const SizedBox(width: 4),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingIsland(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Container(
            width: 102,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: spec.primaryColor.withOpacity(0.25)),
              boxShadow: [
                BoxShadow(
                  color: spec.primaryColor.withOpacity(0.10),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                for (int i = 0; i < navLabels.length; i++) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onSelectNav(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: navIndex == i
                            ? AppUiTemplates.tabColorsFor(i, spec).$1.withOpacity(0.14)
                            : Colors.transparent,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedTemplateNavIcon(
                            index: i,
                            selected: navIndex == i,
                            spec: spec,
                            size: 30,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            navLabels[i],
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: spec.fontFamily,
                              fontSize: 10.5,
                              fontWeight: navIndex == i ? FontWeight.w800 : FontWeight.w600,
                              color: navIndex == i
                                  ? AppUiTemplates.tabColorsFor(i, spec).$1
                                  : cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                const Spacer(),
                developerBadge,
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: content,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactDarkRail(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 76,
          color: spec.darkCanvas ?? const Color(0xFF141418),
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              for (int i = 0; i < navLabels.length; i++) ...[
                Tooltip(
                  message: navLabels[i],
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onSelectNav(i),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: AnimatedTemplateNavIcon(
                        index: i,
                        selected: navIndex == i,
                        spec: spec,
                        size: 38,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(child: developerBadge),
              ),
            ],
          ),
        ),
        Expanded(child: ClipRect(child: content)),
      ],
    );
  }

  Widget _buildOceanGlassRail(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = spec.forceDark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF041C24), Color(0xFF0B1426), Color(0xFF190E2E)]
              : const [Color(0xFFE0F2FE), Color(0xFFF0F9FF), Color(0xFFE0E7FF)],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 116,
            margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0F1D2E).withOpacity(0.78)
                  : Colors.white.withOpacity(0.78),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isDark ? spec.primaryColor.withOpacity(0.45) : Colors.white,
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: spec.primaryColor.withOpacity(0.18),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Column(
              children: [
                for (int i = 0; i < navLabels.length; i++) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onSelectNav(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: navIndex == i
                            ? spec.primaryColor.withOpacity(isDark ? 0.22 : 0.14)
                            : Colors.transparent,
                        border: Border.all(
                          color: navIndex == i
                              ? spec.primaryColor.withOpacity(0.55)
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedTemplateNavIcon(
                            index: i,
                            selected: navIndex == i,
                            spec: spec,
                            size: 30,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            navLabels[i],
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: spec.fontFamily,
                              fontSize: 11,
                              fontWeight: navIndex == i ? FontWeight.w800 : FontWeight.w600,
                              color: navIndex == i
                                  ? (isDark ? Colors.white : spec.primaryColor)
                                  : (isDark ? Colors.white70 : cs.onSurface),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                const Spacer(),
                developerBadge,
              ],
            ),
          ),
          Expanded(child: ClipRect(child: content)),
        ],
      ),
    );
  }
}

class _TopPillTab extends StatelessWidget {
  final int index;
  final String label;
  final UiTemplateSpec spec;
  final bool selected;
  final bool championship;
  final VoidCallback onTap;

  const _TopPillTab({
    required this.index,
    required this.label,
    required this.spec,
    required this.selected,
    required this.championship,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: selected
              ? spec.primaryColor.withOpacity(championship ? 0.25 : 0.14)
              : (championship
                  ? Colors.white.withOpacity(0.06)
                  : cs.surfaceContainerHighest.withOpacity(0.45)),
          border: Border.all(
            color: selected
                ? spec.primaryColor
                : (championship
                    ? spec.primaryColor.withOpacity(0.32)
                    : cs.outlineVariant.withOpacity(0.45)),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedTemplateNavIcon(
              index: index,
              selected: selected,
              spec: spec,
              size: 26,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: spec.fontFamily,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? (championship ? Colors.white : spec.primaryColor)
                    : (championship ? Colors.white70 : cs.onSurface),
              ),
            ),
          ],
        ),
      ),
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
      final cs = Theme.of(ctx).colorScheme;
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titlePadding: const EdgeInsets.fromLTRB(22, 18, 16, 10),
        contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        title: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: cs.primaryContainer,
              child: Icon(Icons.dashboard_customize_rounded, size: 20, color: cs.primary),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Arayüz Modu Seç (30 Tam Kapsamlı Şablon)',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  Text(
                    "Yazı karakterleri, logo konumları, mod seçici, grup tasarımı, ikonlar ve geçiş introları A'dan Z'ye değişir.",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        content: SizedBox(
          width: 880,
          height: 580,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.8,
            ),
            itemCount: AppUiTemplates.all.length,
            itemBuilder: (_, idx) {
              final spec = AppUiTemplates.all[idx];
              final isSelected = spec.id == currentTemplateId;
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  onSelect(spec.id);
                  Navigator.pop(ctx);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: spec.forceDark
                        ? (spec.darkCanvas ?? const Color(0xFF0F172A))
                        : (isSelected
                            ? spec.primaryColor.withOpacity(0.10)
                            : cs.surfaceContainerHighest.withOpacity(0.32)),
                    border: Border.all(
                      color: isSelected
                          ? spec.primaryColor
                          : (spec.forceDark
                              ? spec.primaryColor.withOpacity(0.45)
                              : cs.outlineVariant.withOpacity(0.6)),
                      width: isSelected ? 2.4 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                          gradient: LinearGradient(colors: spec.headerGradient),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(13),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [spec.primaryColor, spec.accentColor],
                                  ),
                                ),
                                child: Icon(
                                  spec.previewIcon,
                                  color: spec.primaryColor.computeLuminance() > 0.65
                                      ? Colors.black
                                      : Colors.white,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            spec.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: spec.fontFamily,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                              color: spec.forceDark ? Colors.white : cs.onSurface,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(8),
                                            color: spec.primaryColor.withOpacity(0.18),
                                          ),
                                          child: Text(
                                            spec.badge,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: spec.primaryColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      spec.subtitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.2,
                                        color: spec.forceDark
                                            ? Colors.white70
                                            : cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: 6),
                                Icon(Icons.check_circle_rounded, color: spec.primaryColor, size: 22),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    },
  );
}
