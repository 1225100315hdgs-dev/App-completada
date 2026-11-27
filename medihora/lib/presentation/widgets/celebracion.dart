import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/services/gamificacion_service.dart';
import '../tema.dart';
import 'componentes.dart';
import 'ui_kit.dart';

/// Muestra la animación de "¡Insignia desbloqueada!" para uno o varios logros.
Future<void> mostrarCelebracion(BuildContext context, List<EstadoLogro> logros) async {
  if (logros.isEmpty) return;
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: Colors.black.withAlpha(150),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, __, ___) => _Celebracion(logros: logros),
    transitionBuilder: (_, animacion, __, hijo) => FadeTransition(
      opacity: animacion,
      child: ScaleTransition(
        scale: CurvedAnimation(parent: animacion, curve: Curves.easeOutBack),
        child: hijo,
      ),
    ),
  );
}

class _Celebracion extends StatefulWidget {
  const _Celebracion({required this.logros});

  final List<EstadoLogro> logros;

  @override
  State<_Celebracion> createState() => _CelebracionState();
}

class _CelebracionState extends State<_Celebracion> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..forward();
  final List<_Papel> _papeles = List.generate(70, (i) => _Papel.azar(math.Random(i * 7919)));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final principal = widget.logros.first;
    final puntos = widget.logros.fold<int>(0, (s, l) => s + l.definicion.puntos);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) => CustomPaint(
                painter: _PintorConfeti(_papeles, _ctrl.value, [c.oro, c.violeta, c.primario, c.azul, c.verde]),
              ),
            ),
          ),
        ),
        Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 340,
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
              decoration: BoxDecoration(
                color: c.tarjeta,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _ctrl,
                    builder: (_, hijo) => Transform.rotate(
                      angle: math.sin(_ctrl.value * math.pi * 4) * 0.08 * (1 - _ctrl.value),
                      child: hijo,
                    ),
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        gradient: c.degradadoJuego,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: c.violeta.withAlpha(90), blurRadius: 30, spreadRadius: 2),
                        ],
                      ),
                      child: Icon(iconoDeNombre(principal.definicion.icono),
                          color: Colors.white, size: 58),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    widget.logros.length == 1 ? '¡Insignia desbloqueada!' : '¡${widget.logros.length} insignias nuevas!',
                    textAlign: TextAlign.center,
                    style: Tema.etiqueta(color: c.violeta, tamano: 14),
                  ),
                  const SizedBox(height: 6),
                  Text(principal.definicion.titulo,
                      textAlign: TextAlign.center, style: Tema.titulo(tamano: 26)),
                  const SizedBox(height: 6),
                  Text(principal.definicion.descripcion,
                      textAlign: TextAlign.center, style: Tema.cuerpo(color: c.textoSuave)),
                  if (widget.logros.length > 1) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final l in widget.logros.skip(1))
                          Pastilla(
                            texto: l.definicion.titulo,
                            icono: iconoDeNombre(l.definicion.icono),
                            color: c.violeta,
                            fondo: c.violetaSuave,
                          ),
                      ],
                    ),
                  ],
                  if (puntos > 0) ...[
                    const SizedBox(height: 14),
                    Pastilla(
                      texto: '+$puntos puntos',
                      icono: Icons.bolt_rounded,
                      color: c.oro,
                      fondo: c.oroSuave,
                    ),
                  ],
                  const SizedBox(height: 22),
                  BotonPrimario(
                    texto: '¡Genial!',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Papel {
  _Papel(this.x, this.retraso, this.velocidad, this.giro, this.tamano, this.color);

  factory _Papel.azar(math.Random r) => _Papel(
        r.nextDouble(),
        r.nextDouble() * 0.35,
        0.7 + r.nextDouble() * 0.8,
        r.nextDouble() * math.pi * 2,
        5 + r.nextDouble() * 7,
        r.nextInt(5),
      );

  final double x;
  final double retraso;
  final double velocidad;
  final double giro;
  final double tamano;
  final int color;
}

class _PintorConfeti extends CustomPainter {
  _PintorConfeti(this.papeles, this.t, this.colores);

  final List<_Papel> papeles;
  final double t;
  final List<Color> colores;

  @override
  void paint(Canvas canvas, Size size) {
    final pintura = Paint();
    for (final p in papeles) {
      final avance = ((t - p.retraso) / (1 - p.retraso)).clamp(0.0, 1.0);
      if (avance <= 0) continue;
      final y = -20 + avance * p.velocidad * (size.height + 40);
      final x = p.x * size.width + math.sin(avance * 6 + p.giro) * 24;
      pintura.color = colores[p.color % colores.length].withAlpha((255 * (1 - avance * 0.6)).round());
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.giro + avance * 8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.tamano, height: p.tamano * 0.5),
          const Radius.circular(2),
        ),
        pintura,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PintorConfeti old) => old.t != t;
}
