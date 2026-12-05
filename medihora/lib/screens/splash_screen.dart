import 'dart:async';

import 'package:flutter/material.dart';

import '../presentation/tema.dart';
import 'auth_gate.dart';

/// Pantalla de inicio: logotipo animado sobre el degradado de la marca.
/// Después pasa al acceso o al panel que corresponde (AuthGate).
class SplashScreen extends StatefulWidget {
  /// Crea [SplashScreen] con los datos indicados.
  const SplashScreen({super.key, this.duracion = const Duration(milliseconds: 1900)});

  /// Duración de [SplashScreen].
  final Duration duracion;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  Timer? _temporizador;

  @override
  void initState() {
    super.initState();
    _temporizador = Timer(widget.duracion, _continuar);
  }

  void _continuar() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const AuthGate(),
        transitionsBuilder: (_, a, __, hijo) => FadeTransition(opacity: a, child: hijo),
      ),
    );
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logo = CurvedAnimation(parent: _ctrl, curve: const Interval(0, 0.6, curve: Curves.easeOutBack));
    final texto = CurvedAnimation(parent: _ctrl, curve: const Interval(0.35, 0.9, curve: Curves.easeOut));
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Tema.marca, Tema.marcaAzul],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: -80,
                right: -60,
                child: _Burbuja(tamano: 240, animacion: _ctrl),
              ),
              Positioned(
                bottom: -100,
                left: -70,
                child: _Burbuja(tamano: 280, animacion: _ctrl),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: logo,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(36),
                          boxShadow: const [
                            BoxShadow(color: Color(0x33000000), blurRadius: 30, offset: Offset(0, 14)),
                          ],
                        ),
                        child: const Icon(Icons.medication_rounded, size: 64, color: Tema.marca),
                      ),
                    ),
                    const SizedBox(height: 26),
                    FadeTransition(
                      opacity: texto,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(texto),
                        child: Column(
                          children: [
                            Text('MediHora', style: Tema.titulo(color: Colors.white, tamano: 40)),
                            const SizedBox(height: 6),
                            Text(
                              'Tu tratamiento, a tiempo y en compañía',
                              style: Tema.cuerpo(color: Colors.white.withAlpha(225), tamano: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 36,
                child: FadeTransition(
                  opacity: texto,
                  child: const Center(
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.tamano, required this.animacion});

  final double tamano;
  final Animation<double> animacion;

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.6, end: 1).animate(
        CurvedAnimation(parent: animacion, curve: Curves.easeOut),
      ),
      child: Container(
        width: tamano,
        height: tamano,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withAlpha(26)),
      ),
    );
  }
}
