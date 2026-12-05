import 'package:flutter/material.dart';

import '../../domain/value_objects/rol.dart';
import '../tema.dart';
import 'componentes.dart';
import 'ui_kit.dart';

/// Etiqueta con el tipo de usuario.
class RolChip extends StatelessWidget {
  /// Crea [RolChip] con los datos indicados.
  const RolChip({super.key, required this.rol});

  /// Rol del usuario en la app.
  final RolUsuario rol;

  @override
  Widget build(BuildContext context) {
    final color = colorDeRol(context, rol);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(context.esOscuro ? 50 : 28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconoDeRol(rol), size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            rol.etiqueta,
            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

/// Número grande con su etiqueta (tarjetas KPI de los paneles).
class MediStat extends StatelessWidget {
  /// Crea [MediStat] con los datos indicados.
  const MediStat({
    super.key,
    required this.icono,
    required this.valor,
    required this.etiqueta,
    this.color,
    this.fondo,
    this.sufijo = '',
    this.detalle,
    this.onTap,
  });

  /// Ícono que se muestra.
  final IconData icono;
  /// Valor que se muestra.
  final num valor;
  /// Etiqueta visible de [MediStat].
  final String etiqueta;

  /// Si son null, color de la marca.
  final Color? color;
  /// Color de fondo.
  final Color? fondo;
  /// Texto que se muestra al final.
  final String sufijo;
  /// Detalle adicional de [MediStat].
  final String? detalle;
  /// Acción al tocar.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final col = color ?? c.primario;
    return MediTarjeta(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: fondo ?? c.primarioSuave,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icono, color: col, size: 22),
              ),
              const Spacer(),
              if (onTap != null) Icon(Icons.arrow_outward_rounded, size: 18, color: c.textoSuave),
            ],
          ),
          const SizedBox(height: 12),
          NumeroAnimado(valor: valor, sufijo: sufijo, estilo: Tema.titulo(tamano: 30)),
          const SizedBox(height: 2),
          Text(etiqueta,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
          if (detalle != null) ...[
            const SizedBox(height: 4),
            Text(detalle!, style: Tema.etiqueta(color: col, tamano: 12.5)),
          ],
        ],
      ),
    );
  }
}

/// Acceso grande a una lista o pantalla (con flecha a la derecha).
class MediAcceso extends StatelessWidget {
  /// Crea [MediAcceso] con los datos indicados.
  const MediAcceso({
    super.key,
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  /// Ícono que se muestra.
  final IconData icono;
  /// Título que se muestra.
  final String titulo;
  /// Texto secundario de [MediAcceso].
  final String subtitulo;
  /// Acción al tocar.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MediTarjeta(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: c.primarioSuave, borderRadius: BorderRadius.circular(14)),
              child: Icon(icono, color: c.primario, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: Tema.subtitulo(tamano: 17)),
                  const SizedBox(height: 2),
                  Text(subtitulo, style: Tema.cuerpo(color: c.textoSuave, tamano: 15)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textoSuave, size: 26),
          ],
        ),
    );
  }
}

/// Estado vacío: un icono, un título y una explicación de qué hacer.
class EstadoVacio extends StatelessWidget {
  /// Crea [EstadoVacio] con los datos indicados.
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.mensaje,
  });

  /// Ícono que se muestra.
  final IconData icono;
  /// Título que se muestra.
  final String titulo;
  /// Mensaje que se muestra al usuario.
  final String? mensaje;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [c.primarioSuave, c.azulSuave],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(32),
              ),
              child: Icon(icono, size: 50, color: c.primario),
            ),
            const SizedBox(height: 18),
            Text(titulo, textAlign: TextAlign.center, style: Tema.subtitulo(tamano: 20)),
            if (mensaje != null) ...[
              const SizedBox(height: 6),
              Text(
                mensaje!,
                textAlign: TextAlign.center,
                style: Tema.cuerpo(color: c.textoSuave),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Devuelve ícono de rol.
IconData iconoDeRol(RolUsuario rol) {
  switch (rol) {
    case RolUsuario.paciente:
      return Icons.elderly_rounded;
    case RolUsuario.cuidador:
      return Icons.volunteer_activism_rounded;
    case RolUsuario.profesional:
      return Icons.medical_services_rounded;
    case RolUsuario.admin:
      return Icons.admin_panel_settings_rounded;
  }
}

/// Devuelve color de rol.
Color colorDeRol(BuildContext context, RolUsuario rol) {
  final c = context.c;
  switch (rol) {
    case RolUsuario.paciente:
      return c.primario;
    case RolUsuario.cuidador:
      return c.azul;
    case RolUsuario.profesional:
      return c.violeta;
    case RolUsuario.admin:
      return c.oro;
  }
}
