import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/embedded_logos.dart';
import 'ui_template_shell.dart';
import 'window_fullscreen_stub.dart'
    if (dart.library.ffi) 'window_fullscreen_win.dart';

bool toggleAppFullscreenMode() => toggleAppFullscreenModePlatform();

class SplashIntroScreen extends StatefulWidget {
  final VoidCallback onFinished;
  final bool showSchoolLogo;
  final bool showAnaligMode;
  final Duration duration;

  const SplashIntroScreen({
    super.key,
    required this.onFinished,
    this.showSchoolLogo = false,
    this.showAnaligMode = false,
    this.duration = const Duration(milliseconds: 5000),
  });

  @override
  State<SplashIntroScreen> createState() => _SplashIntroScreenState();
}

class _SplashIntroScreenState extends State<SplashIntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _mainCtrl;
  late final AnimationController _pulseCtrl;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _shuttleFlight;
  late final Animation<double> _titleOpacity;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _subtitleOpacity;
  late final Animation<double> _progressAnim;
  late final Animation<double> _exitFade;

  bool _completed = false;

  @override
  void initState() {
    super.initState();

    _mainCtrl = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _logoScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
      ),
    );

    _logoOpacity = Tween<double>(begin: 1.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.15, curve: Curves.easeOut),
      ),
    );

    _shuttleFlight = Tween<double>(begin: 0.15, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    _titleOpacity = Tween<double>(begin: 1.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.20, curve: Curves.easeOut),
      ),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOutCubic),
      ),
    );

    _subtitleOpacity = Tween<double>(begin: 1.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
      ),
    );

    _progressAnim = Tween<double>(begin: 0.12, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.90, curve: Curves.easeInOutCubic),
      ),
    );

    _exitFade = Tween<double>(begin: 1.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 1.0, curve: Curves.linear),
      ),
    );

    _mainCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
      }
    });

    _mainCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      applyTrueFullscreenOnLaunchPlatform();
    });
  }

  void _finish() {
    if (_completed) return;
    _completed = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _mainCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenW = MediaQuery.of(context).size.width;
    final isMobile = screenW < 600;

    final uiSpec = AppUiTemplates.active;
    final bool useCustomIntro = uiSpec.id != 'classic';
    final Color bgTop = useCustomIntro
        ? uiSpec.headerGradient.first
        : (isDark ? const Color(0xFF070B14) : const Color(0xFF062C30));
    final Color bgMid = useCustomIntro
        ? (uiSpec.darkCanvas ??
            Color.lerp(uiSpec.primaryColor, const Color(0xFF0A0F1E), 0.72)!)
        : (isDark ? const Color(0xFF10192D) : const Color(0xFF0A4D52));
    final Color bgBot = useCustomIntro
        ? Color.lerp(uiSpec.headerGradient.last, Colors.black, 0.55)!
        : (isDark ? const Color(0xFF0A0816) : const Color(0xFF041C24));
    final Color accent = useCustomIntro
        ? uiSpec.primaryColor
        : (isDark ? scheme.primary : const Color(0xFF26E2B3));
    final Color accent2 = useCustomIntro
        ? uiSpec.accentColor
        : (isDark ? scheme.secondary : const Color(0xFF00B4D8));

    final double logoH = isMobile ? 46.0 : 66.0;
    final double divSpace = isMobile ? 10.0 : 18.0;

    return Scaffold(
      body: SafeArea(
        child: GestureDetector(
          onTap: _finish,
          child: AnimatedBuilder(
            animation: Listenable.merge([_mainCtrl, _pulseCtrl]),
            builder: (context, _) {
              return Opacity(
                opacity: _exitFade.value,
                child: SizedBox.expand(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [bgTop, bgMid, bgBot],
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _IntroBackgroundPainter(
                              progress: _mainCtrl.value,
                              pulse: _pulseCtrl.value,
                              accent: accent,
                              accent2: accent2,
                              introStyle: uiSpec.introStyle,
                            ),
                          ),
                        ),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: isMobile ? 18 : 28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    height: isMobile ? 52 : 64,
                                    width: isMobile ? 220 : 260,
                                    child: CustomPaint(
                                      painter: _ShuttleArcPainter(
                                        t: _shuttleFlight.value,
                                        accent: accent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Opacity(
                                    opacity: _logoOpacity.value,
                                    child: Transform.scale(
                                      scale: _logoScale.value,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: isMobile ? 14 : 22,
                                            vertical: isMobile ? 10 : 14,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.95),
                                            borderRadius: BorderRadius.circular(22),
                                            boxShadow: [
                                              BoxShadow(
                                                color: accent.withOpacity(
                                                  0.28 + 0.16 * _pulseCtrl.value,
                                                ),
                                                blurRadius: 28,
                                                spreadRadius: 2,
                                              ),
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.32),
                                                blurRadius: 18,
                                                offset: const Offset(0, 8),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Image.memory(
                                                kGsbLogoBytes,
                                                height: logoH,
                                                fit: BoxFit.contain,
                                                filterQuality: FilterQuality.medium,
                                              ),
                                              Container(
                                                width: 1.5,
                                                height: logoH * 0.72,
                                                margin: EdgeInsets.symmetric(
                                                  horizontal: divSpace,
                                                ),
                                                color: Colors.black12,
                                              ),
                                              Image.asset(
                                                'assets/images/tbf_logo.png',
                                                height: logoH + 2,
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, __, ___) => Icon(
                                                  Icons.emoji_events_rounded,
                                                  size: logoH * 0.85,
                                                  color: accent,
                                                ),
                                              ),
                                              if (widget.showSchoolLogo || widget.showAnaligMode) ...[
                                                Container(
                                                  width: 1.5,
                                                  height: logoH * 0.72,
                                                  margin: EdgeInsets.symmetric(
                                                    horizontal: divSpace,
                                                  ),
                                                  color: Colors.black12,
                                                ),
                                                Image.memory(
                                                  widget.showAnaligMode
                                                      ? kAnaligLogoBytes
                                                      : kOkulSporlariLogoBytes,
                                                  height: logoH,
                                                  fit: BoxFit.contain,
                                                  filterQuality: FilterQuality.medium,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: isMobile ? 20 : 28),
                                  SlideTransition(
                                    position: _titleSlide,
                                    child: Opacity(
                                      opacity: _titleOpacity.value,
                                      child: Text(
                                        'BADMİNTON MASA HAKEMİ',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: isMobile ? 22 : 30,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: isMobile ? 1.2 : 2.0,
                                          shadows: [
                                            Shadow(
                                              color: accent.withOpacity(0.55),
                                              blurRadius: 14,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Opacity(
                                    opacity: _subtitleOpacity.value,
                                    child: Text(
                                      widget.showAnaligMode
                                          ? 'Anadolu Yıldızlar Ligi Modu  •  Turnuva Yönetim ve Hakemlik Sistemi'
                                          : (widget.showSchoolLogo
                                              ? 'Okul Sporları Modu  •  Turnuva Yönetim ve Hakemlik Sistemi'
                                              : 'Turnuva Yönetim ve Hakemlik Sistemi  •  Sürüm 2.0'),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.82),
                                        fontSize: isMobile ? 12.5 : 14,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: isMobile ? 22 : 30),
                                  SizedBox(
                                    width: isMobile ? 220 : 260,
                                    child: Column(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Container(
                                            height: 5,
                                            color: Colors.white.withOpacity(0.14),
                                            alignment: Alignment.centerLeft,
                                            child: FractionallySizedBox(
                                              widthFactor: _progressAnim.value.clamp(0.0, 1.0),
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [accent, accent2],
                                                  ),
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Opacity(
                                          opacity: _subtitleOpacity.value,
                                          child: Text(
                                            'Geliştirici: Dinçer GERÇELER',
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.62),
                                              fontSize: 12,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 16,
                          bottom: 14,
                          child: Opacity(
                            opacity: 0.72,
                            child: TextButton.icon(
                              onPressed: _finish,
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.skip_next_rounded, size: 18),
                              label: const Text(
                                'Geç',
                                style: TextStyle(fontSize: 12.5),
                              ),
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
      ),
    );
  }
}

class _IntroBackgroundPainter extends CustomPainter {
  final double progress;
  final double pulse;
  final Color accent;
  final Color accent2;
  final IntroVisualStyle introStyle;

  _IntroBackgroundPainter({
    required this.progress,
    required this.pulse,
    required this.accent,
    required this.accent2,
    this.introStyle = IntroVisualStyle.classicCourt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    if (introStyle == IntroVisualStyle.cyberGrid) {
      final gridPaint = Paint()
        ..color = accent.withOpacity(0.14)
        ..strokeWidth = 1.0;
      const step = 44.0;
      final shift = (progress * step * 2) % step;
      for (double x = -step; x < w + step; x += step) {
        canvas.drawLine(Offset(x + shift, 0), Offset(x + shift, h), gridPaint);
      }
      for (double y = -step; y < h + step; y += step) {
        canvas.drawLine(Offset(0, y + shift), Offset(w, y + shift), gridPaint);
      }
      final scanY = (progress * h * 1.4) % h;
      canvas.drawLine(
        Offset(0, scanY),
        Offset(w, scanY),
        Paint()
          ..color = accent2.withOpacity(0.45)
          ..strokeWidth = 2.4,
      );
    } else if (introStyle == IntroVisualStyle.galaxyStars) {
      final starPaint = Paint()..color = Colors.white;
      for (int i = 0; i < 42; i++) {
        final sx = ((i * 197.3) % 1.0) * w;
        final sy = ((i * 83.7 + progress * 0.12) % 1.0) * h;
        final tw = 0.35 + 0.65 * math.sin((progress * 4 * math.pi) + i).abs();
        starPaint.color = (i % 3 == 0 ? accent2 : Colors.white).withOpacity(tw * 0.85);
        canvas.drawCircle(Offset(sx, sy), (i % 4 == 0 ? 2.4 : 1.3), starPaint);
      }
    } else if (introStyle == IntroVisualStyle.auroraWaves) {
      for (int b = 0; b < 3; b++) {
        final path = Path();
        final baseY = h * (0.22 + b * 0.25);
        path.moveTo(0, baseY);
        for (double x = 0; x <= w; x += 40) {
          final dy = math.sin((x / w * 2.5 * math.pi) + progress * 2 * math.pi + b) * 34;
          path.lineTo(x, baseY + dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = (b.isEven ? accent : accent2).withOpacity(0.18)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 28
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
        );
      }
    } else if (introStyle == IntroVisualStyle.royalSpotlight) {
      for (int s = 0; s < 2; s++) {
        final origin = Offset(s == 0 ? 0 : w, 0);
        final sweepX = s == 0
            ? w * (0.35 + 0.25 * math.sin(progress * 2 * math.pi))
            : w * (0.65 - 0.25 * math.sin(progress * 2 * math.pi));
        final beam = Path()
          ..moveTo(origin.dx, origin.dy)
          ..lineTo(sweepX - 110, h)
          ..lineTo(sweepX + 110, h)
          ..close();
        canvas.drawPath(
          beam,
          Paint()..color = accent2.withOpacity(0.08 + 0.04 * pulse),
        );
      }
    } else if (introStyle == IntroVisualStyle.geometricPrism) {
      canvas.save();
      canvas.translate(w / 2, h / 2);
      canvas.rotate(progress * math.pi * 0.6);
      for (int k = 1; k <= 4; k++) {
        final sz = k * 95.0 + pulse * 14;
        final rect = Rect.fromCenter(center: Offset.zero, width: sz, height: sz);
        canvas.drawRect(
          rect,
          Paint()
            ..color = (k.isEven ? accent : accent2).withOpacity(0.15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
      canvas.restore();
    }

    final glow1 = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withOpacity(0.16 + 0.06 * pulse),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.shortestSide * 0.65));
    canvas.drawCircle(center, size.shortestSide * 0.65, glow1);

    for (int i = 0; i < 3; i++) {
      final r = (size.shortestSide * (0.24 + i * 0.14)) * (0.85 + 0.25 * progress);
      final ringPaint = Paint()
        ..color = (i.isEven ? accent : accent2).withOpacity((0.14 - i * 0.035).clamp(0.02, 0.2))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawCircle(center, r, ringPaint);
    }

    final courtPaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final marginX = size.width * 0.12;
    final marginY = size.height * 0.12;
    final courtRect = Rect.fromLTRB(
      marginX,
      marginY,
      size.width - marginX,
      size.height - marginY,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(courtRect, const Radius.circular(18)),
      courtPaint,
    );
    canvas.drawLine(
      Offset(marginX, size.height / 2),
      Offset(size.width - marginX, size.height / 2),
      courtPaint,
    );
    canvas.drawLine(
      Offset(size.width / 2, marginY),
      Offset(size.width / 2, size.height - marginY),
      courtPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _IntroBackgroundPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.pulse != pulse;
}

class _ShuttleArcPainter extends CustomPainter {
  final double t;
  final Color accent;

  _ShuttleArcPainter({required this.t, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.01) return;

    final start = Offset(18, size.height - 10);
    final control = Offset(size.width * 0.5, -14);
    final end = Offset(size.width - 26, size.height - 14);

    Offset eval(double u) {
      final inv = 1 - u;
      return Offset(
        inv * inv * start.dx + 2 * inv * u * control.dx + u * u * end.dx,
        inv * inv * start.dy + 2 * inv * u * control.dy + u * u * end.dy,
      );
    }

    final trailPath = Path();
    const steps = 36;
    final maxStep = (steps * t).round().clamp(1, steps);
    for (int i = 0; i <= maxStep; i++) {
      final p = eval(i / steps);
      if (i == 0) {
        trailPath.moveTo(p.dx, p.dy);
      } else {
        trailPath.lineTo(p.dx, p.dy);
      }
    }

    canvas.drawPath(
      trailPath,
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.transparent, accent.withOpacity(0.85)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    final pos = eval(t);
    final prev = eval((t - 0.03).clamp(0.0, 1.0));
    final angle = math.atan2(pos.dy - prev.dy, pos.dx - prev.dx);

    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angle);

    final featherPath = Path()
      ..moveTo(-14, -7)
      ..lineTo(-2, -3)
      ..lineTo(-2, 3)
      ..lineTo(-14, 7)
      ..close();
    canvas.drawPath(
      featherPath,
      Paint()..color = Colors.white.withOpacity(0.92),
    );
    canvas.drawLine(
      const Offset(-2, -3.2),
      const Offset(-2, 3.2),
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(
      const Offset(2, 0),
      4.2,
      Paint()..color = accent,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShuttleArcPainter oldDelegate) => oldDelegate.t != t;
}
