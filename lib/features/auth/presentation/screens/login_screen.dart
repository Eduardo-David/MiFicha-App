import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'register_ocr_screen.dart';
import 'sign_in_screen.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginTap;
  final VoidCallback? onRegisterTap;
  final VoidCallback? onGuestTap;

  const LoginScreen({
    super.key,
    this.onLoginTap,
    this.onRegisterTap,
    this.onGuestTap,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  // Controlador principal para la entrada secuencial (staggered)
  late final AnimationController _entryController;

  // Controlador continuo para el movimiento sutil ambiental del fondo y pulso
  late final AnimationController _ambientController;

  // Fases de animación de entrada
  late final Animation<double> _bgFade;
  late final Animation<double> _topCrossProgress;
  late final Animation<double> _topPulseProgress;
  late final Animation<double> _brandTextFade;
  late final Animation<Offset> _brandTextSlide;

  late final Animation<double> _centerIllustrationScale;
  late final Animation<double> _centerIllustrationFade;
  late final Animation<double> _heartPulseProgress;

  late final Animation<double> _loginBtnFade;
  late final Animation<Offset> _loginBtnSlide;
  late final Animation<double> _registerBtnFade;
  late final Animation<Offset> _registerBtnSlide;
  // ignore: unused_field
  late final Animation<double> _guestBtnFade;

  // Paleta de colores seria y clínica
  static const Color _navyPrimary = Color(0xFF1E3246);
  static const Color _emeraldMuted = Color(0xFF437C68);
  // static const Color _slateText = Color(0xFF334155);

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);

    // 1. Fondo (0% - 25%)
    _bgFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
    );

    // 2. Emblema superior: Cruz + Pulso + Texto MiFicha (15% - 55%)
    _topCrossProgress = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.15, 0.40, curve: Curves.easeOutCubic),
    );
    _topPulseProgress = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.32, 0.55, curve: Curves.easeInOutCubic),
    );
    _brandTextFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.30, 0.55, curve: Curves.easeOut),
    );
    _brandTextSlide =
        Tween<Offset>(begin: const Offset(0.08, 0.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entryController,
            curve: const Interval(0.30, 0.55, curve: Curves.easeOutCubic),
          ),
        );

    // 3. Ilustración central: Estetoscopio + Corazón + Pulso (35% - 75%)
    _centerIllustrationFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.35, 0.62, curve: Curves.easeOut),
    );
    _centerIllustrationScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.35, 0.65, curve: Curves.easeOutCubic),
      ),
    );
    _heartPulseProgress = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.55, 0.82, curve: Curves.easeInOutCubic),
    );

    // 4. Botones inferiores en cascada (62% - 100%)
    _loginBtnFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.62, 0.82, curve: Curves.easeOut),
    );
    _loginBtnSlide =
        Tween<Offset>(begin: const Offset(0.0, 0.25), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entryController,
            curve: const Interval(0.62, 0.82, curve: Curves.easeOutCubic),
          ),
        );

    _registerBtnFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.72, 0.92, curve: Curves.easeOut),
    );
    _registerBtnSlide =
        Tween<Offset>(begin: const Offset(0.0, 0.25), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entryController,
            curve: const Interval(0.72, 0.92, curve: Curves.easeOutCubic),
          ),
        );

    _guestBtnFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.82, 1.0, curve: Curves.easeOut),
    );

    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      body: Stack(
        children: [
          // Capa 1: Fondo clínico con cuadrícula, nodos y pulso ambiental
          Positioned.fill(
            child: FadeTransition(
              opacity: _bgFade,
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _ClinicalBackgroundPainter(
                      ambientValue: _ambientController.value,
                    ),
                  );
                },
              ),
            ),
          ),

          // Capa 2: Contenido principal con SafeArea
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                children: [
                  const SizedBox(height: 36),

                  // Encabezado: Logo geométrico + Texto "MiFicha"
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 54,
                        height: 54,
                        child: AnimatedBuilder(
                          animation: _entryController,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: _TopBrandLogoPainter(
                                crossProgress: _topCrossProgress.value,
                                pulseProgress: _topPulseProgress.value,
                                navyColor: _navyPrimary,
                                emeraldColor: _emeraldMuted,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 14),
                      FadeTransition(
                        opacity: _brandTextFade,
                        child: SlideTransition(
                          position: _brandTextSlide,
                          child: const Text(
                            'MiFicha',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: _navyPrimary,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Spacer(flex: 2),

                  // Ilustración Central: Estetoscopio + Corazón con latido sutil
                  FadeTransition(
                    opacity: _centerIllustrationFade,
                    child: ScaleTransition(
                      scale: _centerIllustrationScale,
                      child: SizedBox(
                        width: 270,
                        height: 230,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([
                            _entryController,
                            _ambientController,
                          ]),
                          builder: (context, _) {
                            return CustomPaint(
                              painter: _StethoscopeHeartPainter(
                                pulseProgress: _heartPulseProgress.value,
                                ambientBeat: _ambientController.value,
                                navyColor: _navyPrimary,
                                emeraldColor: _emeraldMuted,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  const Spacer(flex: 3),

                  // Botón LOGIN
                  FadeTransition(
                    opacity: _loginBtnFade,
                    child: SlideTransition(
                      position: _loginBtnSlide,
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed:
                              widget.onLoginTap ??
                              () {
                                // TODO: Navegar a tu LoginScreen actual
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => SignInScreen(
                                      onGoToRegister: () {
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const RegisterOcrScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _navyPrimary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Iniciar Sesión',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Botón REGISTER
                  FadeTransition(
                    opacity: _registerBtnFade,
                    child: SlideTransition(
                      position: _registerBtnSlide,
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: OutlinedButton(
                          onPressed:
                              widget.onRegisterTap ??
                              () {
                                // TODO: Navegar a tu RegisterScreen
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => RegisterOcrScreen(
                                      onGoToLogin: () {
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const RegisterOcrScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: _navyPrimary,
                            side: const BorderSide(
                              color: _navyPrimary,
                              width: 1.3,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Registrarse',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  /*/ Enlace inferior: Continue as a guest
                  FadeTransition(
                    opacity: _guestBtnFade,
                    child: TextButton(
                      onPressed: widget.onGuestTap ??
                          () {
                            // TODO: Navegar como invitado
                          },
                      style: TextButton.styleFrom(
                        foregroundColor: _slateText,
                      ),
                      child: const Text(
                        'Continue as a guest',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
*/
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Painter 1: Fondo clínico con degradado suave, cuadrícula y red de nodos
class _ClinicalBackgroundPainter extends CustomPainter {
  final double ambientValue;

  _ClinicalBackgroundPainter({required this.ambientValue});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Degradado base sobrio
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF7F9F8), Color(0xFFEBF1EE), Color(0xFFDEE8E4)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. Cuadrícula clínica muy tenue en esquinas opuestas
    final gridPaint = Paint()
      ..color = const Color(0xFF1E3246).withValues(alpha: 0.045)
      ..strokeWidth = 1.0;

    const step = 26.0;
    // Zona superior derecha
    for (double x = size.width * 0.45; x < size.width; x += step) {
      canvas.drawLine(
        Offset(x, size.height * 0.12),
        Offset(x, size.height * 0.45),
        gridPaint,
      );
    }
    for (double y = size.height * 0.12; y < size.height * 0.45; y += step) {
      canvas.drawLine(
        Offset(size.width * 0.45, y),
        Offset(size.width, y),
        gridPaint,
      );
    }

    // Zona inferior izquierda
    for (double x = 0; x < size.width * 0.55; x += step) {
      canvas.drawLine(
        Offset(x, size.height * 0.48),
        Offset(x, size.height * 0.78),
        gridPaint,
      );
    }
    for (double y = size.height * 0.48; y < size.height * 0.78; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width * 0.55, y), gridPaint);
    }

    // 3. Red de nodos con movimiento ambiental sutil
    final shift = (ambientValue - 0.5) * 6.0;
    final nodes = <Offset>[
      Offset(size.width * 0.72 + shift, size.height * 0.24 - shift),
      Offset(size.width * 0.88 - shift, size.height * 0.28 + shift),
      Offset(size.width * 0.80 + shift, size.height * 0.36 + shift),
      Offset(size.width * 0.94, size.height * 0.38 - shift),
      Offset(size.width * 0.14 - shift, size.height * 0.58 + shift),
      Offset(size.width * 0.28 + shift, size.height * 0.63 - shift),
      Offset(size.width * 0.18 + shift, size.height * 0.71 + shift),
    ];

    final linePaint = Paint()
      ..color = const Color(0xFF437C68).withValues(alpha: 0.12)
      ..strokeWidth = 1.0;

    final nodePaint = Paint()
      ..color = const Color(0xFF437C68).withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;

    final connections = [
      [0, 1],
      [1, 2],
      [0, 2],
      [1, 3],
      [2, 3],
      [4, 5],
      [5, 6],
      [4, 6],
    ];

    for (final pair in connections) {
      canvas.drawLine(nodes[pair[0]], nodes[pair[1]], linePaint);
    }
    for (final node in nodes) {
      canvas.drawCircle(node, 2.5, nodePaint);
    }

    // 4. Línea de pulso sutil en el lateral derecho
    final wavePaint = Paint()
      ..color = const Color(0xFF437C68).withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final wy = size.height * 0.55;
    final wx = size.width * 0.72;
    final wavePath = Path()
      ..moveTo(wx, wy)
      ..lineTo(wx + 18, wy)
      ..lineTo(wx + 24, wy - 12)
      ..lineTo(wx + 30, wy + 16)
      ..lineTo(wx + 36, wy - 18)
      ..lineTo(wx + 42, wy + 10)
      ..lineTo(wx + 48, wy)
      ..lineTo(size.width, wy);

    canvas.drawPath(wavePath, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _ClinicalBackgroundPainter oldDelegate) {
    return oldDelegate.ambientValue != ambientValue;
  }
}

/// Painter 2: Emblema superior bicolor (cruz geométrica + pulso)
class _TopBrandLogoPainter extends CustomPainter {
  final double crossProgress;
  final double pulseProgress;
  final Color navyColor;
  final Color emeraldColor;

  _TopBrandLogoPainter({
    required this.crossProgress,
    required this.pulseProgress,
    required this.navyColor,
    required this.emeraldColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (crossProgress <= 0) return;

    canvas.save();
    // Revelado limpio de abajo hacia arriba
    final revealTop = size.height * (1.0 - crossProgress);
    canvas.clipRect(Rect.fromLTRB(0, revealTop, size.width, size.height));

    final armW = size.width * 0.34;
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Mitad izquierda en azul marino
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, cx - 1, size.height));
    _drawCrossShape(canvas, size, armW, navyColor);
    canvas.restore();

    // Mitad derecha en verde esmeralda sobrio
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(cx + 1, 0, size.width, size.height));
    _drawCrossShape(canvas, size, armW, emeraldColor);
    canvas.restore();

    // Línea de pulso blanca que cruza el emblema
    if (pulseProgress > 0) {
      final pulsePath = Path()
        ..moveTo(0, cy)
        ..lineTo(cx - 10, cy)
        ..lineTo(cx - 5, cy - 11)
        ..lineTo(cx, cy + 13)
        ..lineTo(cx + 5, cy - 9)
        ..lineTo(cx + 10, cy)
        ..lineTo(size.width, cy);

      final pulsePaint = Paint()
        ..color = const Color(0xFFF7F9F8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      for (final metric in pulsePath.computeMetrics()) {
        canvas.drawPath(
          metric.extractPath(0, metric.length * pulseProgress),
          pulsePaint,
        );
      }
    }

    canvas.restore();
  }

  void _drawCrossShape(Canvas canvas, Size size, double armW, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final rectV = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: armW,
        height: size.height,
      ),
      const Radius.circular(3),
    );
    final rectH = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width,
        height: armW,
      ),
      const Radius.circular(3),
    );

    canvas.drawRRect(rectV, paint);
    canvas.drawRRect(rectH, paint);
  }

  @override
  bool shouldRepaint(covariant _TopBrandLogoPainter oldDelegate) {
    return oldDelegate.crossProgress != crossProgress ||
        oldDelegate.pulseProgress != pulseProgress;
  }
}

/// Painter 3: Ilustración central del estetoscopio y corazón clínico
class _StethoscopeHeartPainter extends CustomPainter {
  final double pulseProgress;
  final double ambientBeat;
  final Color navyColor;
  final Color emeraldColor;

  _StethoscopeHeartPainter({
    required this.pulseProgress,
    required this.ambientBeat,
    required this.navyColor,
    required this.emeraldColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final tubePaint = Paint()
      ..color = navyColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final earPaint = Paint()
      ..color = emeraldColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;

    // 1. Auriculares superiores (izquierda)
    final leftEar = Path()
      ..moveTo(w * 0.16, h * 0.08)
      ..quadraticBezierTo(w * 0.10, h * 0.08, w * 0.10, h * 0.22)
      ..lineTo(w * 0.10, h * 0.30);

    final rightEar = Path()
      ..moveTo(w * 0.34, h * 0.08)
      ..quadraticBezierTo(w * 0.40, h * 0.08, w * 0.40, h * 0.22)
      ..lineTo(w * 0.40, h * 0.30);

    canvas.drawPath(leftEar, earPaint);
    canvas.drawPath(rightEar, earPaint);

    // Olivas auriculares
    final tipPaint = Paint()..color = emeraldColor;
    canvas.drawCircle(Offset(w * 0.17, h * 0.08), 4.5, tipPaint);
    canvas.drawCircle(Offset(w * 0.33, h * 0.08), 4.5, tipPaint);

    // 2. Arco del estetoscopio y tubo hacia el corazón y campana
    final chestPieceTube = Path()
      ..moveTo(w * 0.10, h * 0.30)
      ..cubicTo(w * 0.10, h * 0.56, w * 0.40, h * 0.56, w * 0.40, h * 0.30)
      ..moveTo(w * 0.25, h * 0.50)
      ..lineTo(w * 0.25, h * 0.72)
      ..cubicTo(w * 0.25, h * 0.90, w * 0.42, h * 0.90, w * 0.46, h * 0.80);

    canvas.drawPath(chestPieceTube, tubePaint);

    // Arco derecho hacia la campana
    final bellTube = Path()
      ..moveTo(w * 0.61, h * 0.56)
      ..cubicTo(w * 0.65, h * 0.38, w * 0.84, h * 0.38, w * 0.84, h * 0.66);
    canvas.drawPath(bellTube, tubePaint);

    // Campana circular inferior derecha
    final bellCenter = Offset(w * 0.84, h * 0.76);
    canvas.drawCircle(bellCenter, 19, Paint()..color = navyColor);
    canvas.drawCircle(
      bellCenter,
      12.5,
      Paint()..color = const Color(0xFFF7F9F8),
    );
    canvas.drawCircle(bellCenter, 8.5, Paint()..color = emeraldColor);

    // 3. Corazón geométrico central con latido ambiental muy suave
    final beatScale = 1.0 + math.sin(ambientBeat * math.pi) * 0.025;
    final heartCenter = Offset(w * 0.51, h * 0.68);

    canvas.save();
    canvas.translate(heartCenter.dx, heartCenter.dy);
    canvas.scale(beatScale);
    canvas.translate(-heartCenter.dx, -heartCenter.dy);

    final heartPath = Path()
      ..moveTo(heartCenter.dx, heartCenter.dy + 34)
      ..cubicTo(
        heartCenter.dx - 46,
        heartCenter.dy + 6,
        heartCenter.dx - 44,
        heartCenter.dy - 32,
        heartCenter.dx - 18,
        heartCenter.dy - 32,
      )
      ..cubicTo(
        heartCenter.dx - 6,
        heartCenter.dy - 32,
        heartCenter.dx,
        heartCenter.dy - 20,
        heartCenter.dx,
        heartCenter.dy - 16,
      )
      ..cubicTo(
        heartCenter.dx,
        heartCenter.dy - 20,
        heartCenter.dx + 6,
        heartCenter.dy - 32,
        heartCenter.dx + 18,
        heartCenter.dy - 32,
      )
      ..cubicTo(
        heartCenter.dx + 44,
        heartCenter.dy - 32,
        heartCenter.dx + 46,
        heartCenter.dy + 6,
        heartCenter.dx,
        heartCenter.dy + 34,
      );

    // Relleno suave del corazón
    canvas.drawPath(
      heartPath,
      Paint()..color = emeraldColor.withValues(alpha: 0.14),
    );

    // Contorno firme del corazón
    canvas.drawPath(
      heartPath,
      Paint()
        ..color = emeraldColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..strokeJoin = StrokeJoin.round,
    );

    // 4. Onda de pulso interior dibujada progresivamente
    if (pulseProgress > 0) {
      final innerPulse = Path()
        ..moveTo(heartCenter.dx - 34, heartCenter.dy - 2)
        ..lineTo(heartCenter.dx - 14, heartCenter.dy - 2)
        ..lineTo(heartCenter.dx - 8, heartCenter.dy - 12)
        ..lineTo(heartCenter.dx - 2, heartCenter.dy + 14)
        ..lineTo(heartCenter.dx + 4, heartCenter.dy - 16)
        ..lineTo(heartCenter.dx + 10, heartCenter.dy + 8)
        ..lineTo(heartCenter.dx + 15, heartCenter.dy - 2)
        ..lineTo(heartCenter.dx + 34, heartCenter.dy - 2);

      final innerPulsePaint = Paint()
        ..color = navyColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      for (final metric in innerPulse.computeMetrics()) {
        canvas.drawPath(
          metric.extractPath(0, metric.length * pulseProgress),
          innerPulsePaint,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StethoscopeHeartPainter oldDelegate) {
    return oldDelegate.pulseProgress != pulseProgress ||
        oldDelegate.ambientBeat != ambientBeat;
  }
}
