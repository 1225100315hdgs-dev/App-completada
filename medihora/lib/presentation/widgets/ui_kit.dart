import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/value_objects/estados.dart';
import '../../domain/value_objects/resumen_diario.dart';
import '../tema.dart';
import 'componentes.dart';

/// Componentes visuales reutilizables de MediHora 2.0.

// ---------------- Animaciones ----------------

/// Hace aparecer a su hijo con un desvanecido y un pequeño desplazamiento.
/// [orden] escalona la entrada de elementos de una lista.
class Aparecer extends StatelessWidget {
  /// Crea [Aparecer] con los datos indicados.
  const Aparecer({super.key, required this.child, this.orden = 0});

  /// Contenido que se muestra dentro.
  final Widget child;
  /// Orden de [Aparecer].
  final int orden;

  @override
  Widget build(BuildContext context) {
    final duracion = Duration(milliseconds: 380 + math.min(orden, 8) * 60);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duracion,
      curve: Tema.curva,
      child: child,
      builder: (context, t, hijo) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 14), child: hijo),
      ),
    );
  }
}

/// Número que cuenta hasta su valor cuando cambia.
class NumeroAnimado extends StatelessWidget {
  /// Crea [NumeroAnimado] con los datos indicados.
  const NumeroAnimado({
    super.key,
    required this.valor,
    this.estilo,
    this.sufijo = '',
    this.decimales = 0,
  });

  /// Valor que se muestra.
  final num valor;
  /// Estilo de [NumeroAnimado].
  final TextStyle? estilo;
  /// Texto que se muestra al final.
  final String sufijo;
  /// Número de decimales.
  final int decimales;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: valor.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text('${v.toStringAsFixed(decimales)}$sufijo', style: estilo),
    );
  }
}

// ---------------- Progreso ----------------

/// Anillo de progreso animado con contenido al centro.
class AnilloProgreso extends StatelessWidget {
  /// Crea [AnilloProgreso] con los datos indicados.
  const AnilloProgreso({
    super.key,
    required this.valor,
    this.tamano = 96,
    this.grosor = 10,
    this.color,
    this.fondo,
    this.child,
  });

  /// De 0 a 1.
  final double valor;
  /// Tamaño en píxeles.
  final double tamano;
  /// Grosor de [AnilloProgreso].
  final double grosor;
  /// Color principal de [AnilloProgreso].
  final Color? color;
  /// Color de fondo.
  final Color? fondo;
  /// Contenido que se muestra dentro.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: tamano,
      height: tamano,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: valor.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, hijo) => CustomPaint(
          painter: _PintorAnillo(
            valor: v,
            grosor: grosor,
            color: color ?? c.primario,
            fondo: fondo ?? c.borde,
          ),
          child: Center(child: hijo),
        ),
        child: child,
      ),
    );
  }
}

class _PintorAnillo extends CustomPainter {
  _PintorAnillo({
    required this.valor,
    required this.grosor,
    required this.color,
    required this.fondo,
  });

  final double valor;
  final double grosor;
  final Color color;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final radio = (math.min(size.width, size.height) - grosor) / 2;
    final rect = Rect.fromCircle(center: centro, radius: radio);
    final base = Paint()
      ..color = fondo
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor;
    canvas.drawCircle(centro, radio, base);
    if (valor <= 0) return;
    final arco = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = grosor;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * valor, false, arco);
  }

  @override
  bool shouldRepaint(_PintorAnillo old) =>
      old.valor != valor || old.color != color || old.fondo != fondo || old.grosor != grosor;
}

/// Barra de progreso redondeada y animada.
class BarraProgreso extends StatelessWidget {
  /// Crea [BarraProgreso] con los datos indicados.
  const BarraProgreso({
    super.key,
    required this.valor,
    this.color,
    this.fondo,
    this.alto = 10,
    this.degradado,
  });

  /// Valor que se muestra.
  final double valor;
  /// Color principal de [BarraProgreso].
  final Color? color;
  /// Color de fondo.
  final Color? fondo;
  /// Altura en píxeles.
  final double alto;
  /// Degradado de colores de fondo.
  final Gradient? degradado;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ClipRRect(
      borderRadius: BorderRadius.circular(alto),
      child: Container(
        height: alto,
        color: fondo ?? c.borde,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: valor.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => FractionallySizedBox(
            widthFactor: v,
            child: Container(
              decoration: BoxDecoration(
                color: degradado == null ? (color ?? c.primario) : null,
                gradient: degradado,
                borderRadius: BorderRadius.circular(alto),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Gráficas ----------------

/// Gráfica de barras del cumplimiento diario (una barra por día).
class GraficaCumplimiento extends StatelessWidget {
  /// Crea [GraficaCumplimiento] con los datos indicados.
  const GraficaCumplimiento({super.key, required this.dias, this.alto = 150});

  /// Días de [GraficaCumplimiento].
  final List<ResumenDiario> dias;
  /// Altura en píxeles.
  final double alto;

  static const List<String> _letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final muchos = dias.length > 10;
    return SizedBox(
      height: alto + 34,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < dias.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: muchos ? 1.5 : 5),
                child: Tooltip(
                  message: dias[i].programadas == 0
                      ? 'Sin tomas'
                      : '${dias[i].tomadas} de ${dias[i].programadas} '
                          '(${dias[i].porcentaje.round()}%)',
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: dias[i].porcentaje / 100),
                        duration: Duration(milliseconds: 500 + i * 40),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) {
                          final d = dias[i];
                          final color = d.programadas == 0
                              ? c.borde
                              : d.cumplido
                                  ? c.verde
                                  : d.tieneOmitidas
                                      ? c.rojo
                                      : c.ambar;
                          return Container(
                            height: math.max(6, alto * (d.programadas == 0 ? 0.04 : v)),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(muchos ? 4 : 8),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        muchos
                            ? (i % 5 == 0 ? '${dias[i].fecha.day}' : '')
                            : _letras[dias[i].fecha.weekday - 1],
                        style: Tema.etiqueta(color: c.textoSuave, tamano: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Barras horizontales con etiqueta y valor (ej. usuarios por rol).
class BarrasHorizontales extends StatelessWidget {
  /// Crea [BarrasHorizontales] con los datos indicados.
  const BarrasHorizontales({super.key, required this.datos});

  /// Color de datos.
  final List<({String etiqueta, int valor, Color color})> datos;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final maximo = datos.fold<int>(1, (m, d) => math.max(m, d.valor));
    return Column(
      children: [
        for (final d in datos)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 130,
                  child: Text(d.etiqueta,
                      overflow: TextOverflow.ellipsis, style: Tema.cuerpo(tamano: 14)),
                ),
                Expanded(child: BarraProgreso(valor: d.valor / maximo, color: d.color, alto: 12)),
                SizedBox(
                  width: 42,
                  child: Text('${d.valor}',
                      textAlign: TextAlign.right,
                      style: Tema.etiqueta(color: c.texto, tamano: 14)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------- Estructura ----------------

/// Título de sección con acción opcional a la derecha ("Ver todo").
class SeccionTitulo extends StatelessWidget {
  /// Crea [SeccionTitulo] con los datos indicados.
  const SeccionTitulo(this.titulo, {super.key, this.accion, this.alPresionar, this.icono});

  /// Título que se muestra.
  final String titulo;
  /// Acción de [SeccionTitulo].
  final String? accion;
  /// Acción que se ejecuta al presionar.
  final VoidCallback? alPresionar;
  /// Ícono que se muestra.
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        children: [
          if (icono != null) ...[
            Icon(icono, size: 20, color: c.primario),
            const SizedBox(width: 8),
          ],
          Expanded(child: Text(titulo, style: Tema.subtitulo(tamano: 18))),
          if (accion != null)
            TextButton(onPressed: alPresionar, child: Text(accion!)),
        ],
      ),
    );
  }
}

/// Cuadrícula que ajusta el número de columnas al ancho disponible.
class Cuadricula extends StatelessWidget {
  /// Crea [Cuadricula] con los datos indicados.
  const Cuadricula({
    super.key,
    required this.children,
    this.anchoMinimo = 160,
    this.espacio = 12,
    this.maxColumnas = 4,
  });

  /// Children de [Cuadricula].
  final List<Widget> children;
  /// Ancho mínimo de [Cuadricula].
  final double anchoMinimo;
  /// Espacio de [Cuadricula].
  final double espacio;
  /// Número de max columnas.
  final int maxColumnas;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, r) {
      final columnas = math.max(1, math.min(maxColumnas, (r.maxWidth / anchoMinimo).floor()));
      final ancho = (r.maxWidth - espacio * (columnas - 1)) / columnas;
      return Wrap(
        spacing: espacio,
        runSpacing: espacio,
        children: [for (final h in children) SizedBox(width: ancho, child: h)],
      );
    });
  }
}

/// Dos columnas en pantallas anchas; una sola columna en teléfonos.
class DosColumnas extends StatelessWidget {
  /// Crea [DosColumnas] con los datos indicados.
  const DosColumnas({
    super.key,
    required this.izquierda,
    required this.derecha,
    this.anchoCorte = 860,
    this.proporcion = 3,
  });

  /// Izquierda de [DosColumnas].
  final List<Widget> izquierda;
  /// Derecha de [DosColumnas].
  final List<Widget> derecha;
  /// Ancho corte de [DosColumnas].
  final double anchoCorte;
  /// Proporcion de [DosColumnas].
  final int proporcion;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, r) {
      if (r.maxWidth < anchoCorte) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...izquierda, ...derecha],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: proporcion,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: izquierda),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 2,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: derecha),
          ),
        ],
      );
    });
  }
}

/// Tarjeta con degradado para el encabezado de un panel.
class TarjetaHero extends StatelessWidget {
  /// Crea [TarjetaHero] con los datos indicados.
  const TarjetaHero({super.key, required this.child, this.degradado, this.padding});

  /// Contenido que se muestra dentro.
  final Widget child;
  /// Degradado de colores de fondo.
  final Gradient? degradado;
  /// Padding de [TarjetaHero].
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final forma = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: forma,
        boxShadow: [
          BoxShadow(
            color: (degradado?.colors.first ?? c.primario).withAlpha(context.esOscuro ? 0 : 60),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: forma,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: degradado ?? c.degradado),
          child: Stack(
            children: [
              const Positioned(right: -30, top: -40, child: _Circulo(tamano: 150, alfa: 28)),
              const Positioned(right: 40, bottom: -60, child: _Circulo(tamano: 110, alfa: 18)),
              Padding(padding: padding ?? const EdgeInsets.all(22), child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _Circulo extends StatelessWidget {
  const _Circulo({required this.tamano, required this.alfa});

  final double tamano;
  final int alfa;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: tamano,
          height: tamano,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withAlpha(alfa)),
        ),
      );
}

/// Pastilla pequeña con icono y texto (sobre fondos de color).
class Pastilla extends StatelessWidget {
  /// Crea [Pastilla] con los datos indicados.
  const Pastilla({
    super.key,
    required this.texto,
    this.icono,
    this.color,
    this.fondo,
  });

  /// Texto que se muestra.
  final String texto;
  /// Ícono que se muestra.
  final IconData? icono;
  /// Color principal de [Pastilla].
  final Color? color;
  /// Color de fondo.
  final Color? fondo;

  @override
  Widget build(BuildContext context) {
    final col = color ?? Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: fondo ?? Colors.white.withAlpha(46),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 16, color: col),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: col, fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

/// Círculo con las iniciales de una persona.
class AvatarIniciales extends StatelessWidget {
  /// Crea [AvatarIniciales] con los datos indicados.
  const AvatarIniciales({super.key, required this.nombre, this.tamano = 44, this.color});

  /// Nombre que se muestra.
  final String nombre;
  /// Tamaño en píxeles.
  final double tamano;
  /// Color principal de [AvatarIniciales].
  final Color? color;

  /// Devuelve iniciales (operación de [AvatarIniciales]).
  static String iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    final a = partes.first[0];
    final b = partes.length > 1 ? partes[1][0] : '';
    return (a + b).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final paleta = [c.primario, c.azul, c.violeta, c.oro, c.verde];
    final col = color ?? paleta[nombre.hashCode.abs() % paleta.length];
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: col.withAlpha(context.esOscuro ? 60 : 36),
        borderRadius: BorderRadius.circular(tamano * 0.34),
      ),
      child: Text(
        iniciales(nombre),
        style: TextStyle(color: col, fontWeight: FontWeight.w800, fontSize: tamano * 0.36),
      ),
    );
  }
}

/// Leyenda de colores de las dosis.
class LeyendaDosis extends StatelessWidget {
  /// Crea [LeyendaDosis] con los datos indicados.
  const LeyendaDosis({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget item(Color color, String texto) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(texto, style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
          ],
        );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        item(c.verde, 'Completada'),
        item(c.ambar, 'Pendiente'),
        item(c.rojo, 'Omitida'),
        item(c.azul, 'Próxima'),
      ],
    );
  }
}

/// Color, fondo e icono de una dosis según su estado (y si todavía no es su hora).
({Color color, Color fondo, IconData icono}) estiloDosis(
  BuildContext context,
  EstadoToma estado, {
  bool proxima = false,
}) {
  final c = context.c;
  switch (estado) {
    case EstadoToma.tomada:
      return (color: c.verde, fondo: c.verdeSuave, icono: Icons.check_rounded);
    case EstadoToma.omitida:
      return (color: c.rojo, fondo: c.rojoSuave, icono: Icons.close_rounded);
    case EstadoToma.pendiente:
      return proxima
          ? (color: c.azul, fondo: c.azulSuave, icono: Icons.upcoming_outlined)
          : (color: c.ambar, fondo: c.ambarSuave, icono: Icons.schedule_rounded);
  }
}

/// Aviso de error de conexión con botón para reintentar.
class BannerConexion extends StatelessWidget {
  /// Crea [BannerConexion] con los datos indicados.
  const BannerConexion({super.key, required this.mensaje, required this.alReintentar, this.alCerrar});

  /// Mensaje que se muestra al usuario.
  final String mensaje;
  /// Acción que se ejecuta al reintentar.
  final VoidCallback alReintentar;
  /// Acción que se ejecuta al cerrar.
  final VoidCallback? alCerrar;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MediTarjeta(
      color: c.rojoSuave,
      bordeColor: c.rojo.withAlpha(90),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, color: c.rojo),
          const SizedBox(width: 10),
          Expanded(child: Text(mensaje, style: Tema.cuerpo(tamano: 14))),
          TextButton(onPressed: alReintentar, child: const Text('Reintentar')),
          if (alCerrar != null)
            IconButton(
              onPressed: alCerrar,
              tooltip: 'Cerrar',
              icon: Icon(Icons.close_rounded, color: c.textoSuave),
            ),
        ],
      ),
    );
  }
}

/// Icono por nombre para logros y recompensas (los catálogos guardan el nombre).
IconData iconoDeNombre(String nombre) {
  switch (nombre) {
    case 'flag':
      return Icons.flag_rounded;
    case 'today':
      return Icons.event_available_rounded;
    case 'fire':
      return Icons.local_fire_department_rounded;
    case 'star':
      return Icons.star_rounded;
    case 'trophy':
      return Icons.emoji_events_rounded;
    case 'medal':
      return Icons.military_tech_rounded;
    case 'alarm':
      return Icons.alarm_on_rounded;
    case 'water':
      return Icons.water_drop_rounded;
    case 'glass':
      return Icons.local_drink_rounded;
    case 'bronze':
    case 'silver':
    case 'gold':
      return Icons.workspace_premium_rounded;
    case 'diploma':
      return Icons.school_rounded;
    case 'crown':
      return Icons.diamond_rounded;
    default:
      return Icons.auto_awesome_rounded;
  }
}

/// Color de una recompensa por su icono.
Color colorDeRecompensa(BuildContext context, String icono) {
  final c = context.c;
  switch (icono) {
    case 'bronze':
      return const Color(0xFFB4693A);
    case 'silver':
      return const Color(0xFF8A98A8);
    case 'gold':
      return c.oro;
    case 'diploma':
      return c.azul;
    case 'crown':
      return c.violeta;
    default:
      return c.primario;
  }
}
