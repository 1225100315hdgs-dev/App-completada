import 'package:flutter/material.dart';

import '../../screens/rutas.dart';
import '../app_scope.dart';
import '../tema.dart';
import 'ui_kit.dart';

const List<String> _dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const List<String> _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

/// Devuelve fecha larga.
String fechaLarga(DateTime d) => '${_dias[d.weekday - 1]} ${d.day} de ${_meses[d.month - 1]}';

/// Devuelve nombre mes.
String nombreMes(int mes) => _meses[mes - 1];

/// Devuelve saludo segun hora.
String saludoSegunHora(DateTime d) {
  if (d.hour < 12) return 'Buenos días';
  if (d.hour < 19) return 'Buenas tardes';
  return 'Buenas noches';
}

/// Campana con el número de notificaciones sin leer.
class CampanaNotificaciones extends StatelessWidget {
  /// Crea [CampanaNotificaciones] con los datos indicados.
  const CampanaNotificaciones({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final n = app.notificacionesSinLeer;
    return IconButton(
      tooltip: n == 0 ? 'Notificaciones' : '$n notificaciones sin leer',
      onPressed: () => Navigator.of(context).pushNamed(rutaNotificaciones),
      style: IconButton.styleFrom(
        backgroundColor: c.tarjeta,
        side: BorderSide(color: c.borde),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
      ),
      icon: Badge(
        isLabelVisible: n > 0,
        label: Text(n > 99 ? '99+' : '$n'),
        child: Icon(n > 0 ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
            color: c.texto),
      ),
    );
  }
}

/// Encabezado de los paneles: avatar, saludo, fecha y campana.
class EncabezadoSaludo extends StatelessWidget {
  /// Crea [EncabezadoSaludo] con los datos indicados.
  const EncabezadoSaludo({super.key, this.subtitulo, this.acciones = const <Widget>[]});

  /// Texto secundario de [EncabezadoSaludo].
  final String? subtitulo;
  /// Acciones de [EncabezadoSaludo].
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final nombre = (app.usuario?.nombre ?? '').trim();
    final corto = nombre.split(' ').first;
    return Row(
      children: [
        AvatarIniciales(nombre: nombre.isEmpty ? '?' : nombre, tamano: 48, color: c.primario),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                corto.isEmpty ? saludoSegunHora(app.ahora) : '${saludoSegunHora(app.ahora)}, $corto',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Tema.titulo(tamano: 23),
              ),
              Text(
                subtitulo ?? _mayuscula(fechaLarga(app.ahora)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Tema.cuerpo(color: c.textoSuave, tamano: 14.5),
              ),
            ],
          ),
        ),
        ...acciones,
        const SizedBox(width: 6),
        const CampanaNotificaciones(),
      ],
    );
  }

  static String _mayuscula(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
