import 'package:flutter/material.dart';

class AppThemePreset {
  final String id;
  final String name;
  final String subtitle;
  final Color previewColor;
  final Color accentColor;
  final bool isDark;
  final ThemeData Function() build;

  const AppThemePreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.previewColor,
    required this.accentColor,
    required this.isDark,
    required this.build,
  });
}

class AppTheme {
  static final List<AppThemePreset> presets = [
    AppThemePreset(
      id: 'zumrut_acik',
      name: 'Klasik Zümrüt',
      subtitle: 'Açık • Ferah yeşil',
      previewColor: const Color(0xFF00796B),
      accentColor: const Color(0xFF26A69A),
      isDark: false,
      build: light,
    ),
    AppThemePreset(
      id: 'neon_buz_acik',
      name: 'Neon Buz',
      subtitle: 'Açık • Beyaz & neon mavi',
      previewColor: const Color(0xFF00B4D8),
      accentColor: const Color(0xFF0096C7),
      isDark: false,
      build: neonIceLight,
    ),
    AppThemePreset(
      id: 'siber_neon_koyu',
      name: 'Siber Neon',
      subtitle: 'Koyu • Siyah, mor & pembe',
      previewColor: const Color(0xFFB026FF),
      accentColor: const Color(0xFFFF2A85),
      isDark: true,
      build: cyberNeonDark,
    ),
    AppThemePreset(
      id: 'federasyon_kirmizi',
      name: 'Federasyon Kırmızısı',
      subtitle: 'Açık • Kırmızı & antrasit',
      previewColor: const Color(0xFFC62828),
      accentColor: const Color(0xFF263238),
      isDark: false,
      build: federationRedLight,
    ),
    AppThemePreset(
      id: 'gece_okyanusu_koyu',
      name: 'Gece Okyanusu',
      subtitle: 'Koyu • Lacivert & camgöbeği',
      previewColor: const Color(0xFF00E5FF),
      accentColor: const Color(0xFF1565C0),
      isDark: true,
      build: dark,
    ),
    AppThemePreset(
      id: 'klasik_koyu',
      name: 'Klasik Koyu',
      subtitle: 'Koyu • Orijinal zümrüt',
      previewColor: const Color(0xFF009688),
      accentColor: const Color(0xFF1E1E1E),
      isDark: true,
      build: classicDark,
    ),
  ];

  static AppThemePreset byId(String id) {
    return presets.firstWhere((p) => p.id == id, orElse: () => presets.first);
  }

  static ThemeData _buildBase({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color cardBg,
    required Color iconColor,
    Color? borderColor,
  }) {
    final pillShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      iconTheme: IconThemeData(color: iconColor),
      appBarTheme: AppBarTheme(
        backgroundColor: cardBg,
        foregroundColor: scheme.onSurface,
        iconTheme: IconThemeData(color: iconColor),
        elevation: 0,
        scrolledUnderElevation: 2,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 1,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: borderColor ?? scheme.outlineVariant.withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: cardBg,
        indicatorColor: Colors.transparent,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: iconColor.withOpacity(0.7)),
        selectedLabelTextStyle: TextStyle(
          color: scheme.primary,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardBg,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: scheme.primary);
          }
          return IconThemeData(color: iconColor.withOpacity(0.7));
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: pillShape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: pillShape),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withOpacity(0.35),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  // 1. Klasik Zumrut (Acik)
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00796B),
      brightness: Brightness.light,
    );
    return _buildBase(
      scheme: scheme,
      scaffoldBg: const Color(0xFFF3F7F6),
      cardBg: Colors.white,
      iconColor: const Color(0xFF00695C),
    );
  }

  // 2. Neon Buz (Acik - Beyaz & Neon Acik Mavi)
  static ThemeData neonIceLight() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00B4D8),
      primary: const Color(0xFF0096C7),
      secondary: const Color(0xFF00B4D8),
      brightness: Brightness.light,
    );
    return _buildBase(
      scheme: scheme,
      scaffoldBg: const Color(0xFFF4FBFF),
      cardBg: Colors.white,
      iconColor: const Color(0xFF0096C7),
      borderColor: const Color(0xFF90E0EF),
    );
  }

  // 3. Siber Neon (Koyu - Siyah, Neon Mor, Mavi & Pembe)
  static ThemeData cyberNeonDark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFB026FF),
      primary: const Color(0xFFD580FF),
      secondary: const Color(0xFFFF2A85),
      tertiary: const Color(0xFF00F0FF),
      brightness: Brightness.dark,
      surface: const Color(0xFF14111F),
    );
    return _buildBase(
      scheme: scheme,
      scaffoldBg: const Color(0xFF0A0812),
      cardBg: const Color(0xFF151226),
      iconColor: const Color(0xFF00F0FF),
      borderColor: const Color(0xFFB026FF).withOpacity(0.45),
    );
  }

  // 4. Federasyon Kirmizisi (Acik - TBF Kirmizi & Antrasit)
  static ThemeData federationRedLight() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFC62828),
      primary: const Color(0xFFC62828),
      secondary: const Color(0xFF37474F),
      brightness: Brightness.light,
    );
    return _buildBase(
      scheme: scheme,
      scaffoldBg: const Color(0xFFFAF6F6),
      cardBg: Colors.white,
      iconColor: const Color(0xFFC62828),
      borderColor: const Color(0xFFFFCDD2),
    );
  }

  // 5. Gece Okyanusu (Koyu - Lacivert & Camgobegi)
  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00B0FF),
      primary: const Color(0xFF40C4FF),
      secondary: const Color(0xFF00E5FF),
      brightness: Brightness.dark,
      surface: const Color(0xFF101926),
    );
    return _buildBase(
      scheme: scheme,
      scaffoldBg: const Color(0xFF0B121C),
      cardBg: const Color(0xFF131F2E),
      iconColor: const Color(0xFF40C4FF),
      borderColor: const Color(0xFF1E3A5F),
    );
  }

  // 6. Klasik Koyu (Orijinal Koyu Zumrut Tema)
  static ThemeData classicDark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00796B),
      brightness: Brightness.dark,
    );
    return _buildBase(
      scheme: scheme,
      scaffoldBg: const Color(0xFF121212),
      cardBg: const Color(0xFF1E1E1E),
      iconColor: const Color(0xFF4DB6AC),
    );
  }
}
