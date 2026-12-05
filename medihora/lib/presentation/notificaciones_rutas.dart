import 'package:flutter/widgets.dart';

import '../domain/entities/notificacion.dart';
import '../domain/value_objects/rol.dart';
import '../screens/rutas.dart';
import 'app_state.dart';

/// A qué pantalla lleva cada notificación (centro de notificaciones, push y avisos locales).
({String ruta, Object? argumento})? destinoDeNotificacion(
  TipoNotificacion tipo,
  String? referencia,
  RolUsuario? rol,
) {
  final ref = (referencia == null || referencia.isEmpty) ? null : referencia;
  final paciente = rol == RolUsuario.paciente;
  switch (tipo) {
    case TipoNotificacion.recordatorio:
    case TipoNotificacion.dosisPendiente:
    case TipoNotificacion.confirmacion:
      if (paciente) return (ruta: rutaAgendaTomas, argumento: null);
      return ref == null ? null : (ruta: rutaSeguimientoPaciente, argumento: ref);
    case TipoNotificacion.tratamiento:
      if (paciente) {
        return ref == null
            ? (ruta: rutaAgendaTomas, argumento: null)
            : (ruta: rutaDetalleMedicamento, argumento: ref);
      }
      return ref == null ? null : (ruta: rutaSeguimientoPaciente, argumento: ref);
    case TipoNotificacion.logro:
    case TipoNotificacion.avance:
      if (paciente) return (ruta: rutaProgreso, argumento: null);
      return ref == null ? null : (ruta: rutaSeguimientoPaciente, argumento: ref);
    case TipoNotificacion.alertaCuidador:
      return ref == null ? null : (ruta: rutaAtenderAlerta, argumento: ref);
    case TipoNotificacion.observacion:
      return paciente ? (ruta: rutaProfesionales, argumento: null) : null;
    case TipoNotificacion.incidencia:
    case TipoNotificacion.reporte:
      return ref == null ? null : (ruta: rutaSeguimientoPaciente, argumento: ref);
    case TipoNotificacion.cita:
      return paciente ? (ruta: rutaCitas, argumento: null) : null;
    case TipoNotificacion.existencias:
      return paciente ? (ruta: rutaFarmacia, argumento: null) : null;
    case TipoNotificacion.propuesta:
      if (paciente) return (ruta: rutaPropuestas, argumento: null);
      return ref == null ? null : (ruta: rutaSeguimientoPaciente, argumento: ref);
    case TipoNotificacion.sistema:
      // "Nuevo paciente": lleva al profesional al seguimiento de ese paciente.
      if (rol == RolUsuario.profesional && ref != null) {
        return (ruta: rutaSeguimientoPaciente, argumento: ref);
      }
      return null;
    case TipoNotificacion.anuncio:
      return null;
  }
}

/// Devuelve tipo de nombre.
TipoNotificacion? tipoDeNombre(String? nombre) {
  for (final t in TipoNotificacion.values) {
    if (t.name == nombre) return t;
  }
  return null;
}

/// Abre la pantalla de una notificación tocada fuera de la app ("tipo|referencia").
void abrirDesdePayload(GlobalKey<NavigatorState> navegador, AppState app, String payload) {
  if (!app.haySesion) return;
  final partes = payload.split('|');
  final tipo = tipoDeNombre(partes.first);
  if (tipo == null) {
    navegador.currentState?.pushNamed(rutaNotificaciones);
    return;
  }
  final destino = destinoDeNotificacion(tipo, partes.length > 1 ? partes[1] : null, app.rol);
  if (destino == null) {
    navegador.currentState?.pushNamed(rutaNotificaciones);
  } else {
    navegador.currentState?.pushNamed(destino.ruta, arguments: destino.argumento);
  }
}
