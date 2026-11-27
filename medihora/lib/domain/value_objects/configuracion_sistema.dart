import '../entities/notificacion.dart';

/// Configuración global que define el administrador.
class ConfiguracionSistema {
  const ConfiguracionSistema({
    this.tiposInactivos = const <TipoNotificacion>{},
    this.gamificacionActiva = true,
    this.exigirVerificacion = false,
  });

  /// Tipos apagados por el administrador (los demás, incluidos los nuevos, están activos).
  final Set<TipoNotificacion> tiposInactivos;

  /// Tipos de notificación que se generan.
  Set<TipoNotificacion> get tiposActivos =>
      TipoNotificacion.values.where((t) => !tiposInactivos.contains(t)).toSet();

  /// Si está apagada, no se muestran puntos ni recompensas.
  final bool gamificacionActiva;

  /// Si está encendida, un profesional solo ve pacientes cuando el administrador
  /// verificó su cédula.
  final bool exigirVerificacion;

  bool activa(TipoNotificacion tipo) => !tiposInactivos.contains(tipo);

  ConfiguracionSistema copiarCon({
    Set<TipoNotificacion>? tiposActivos,
    bool? gamificacionActiva,
    bool? exigirVerificacion,
  }) =>
      ConfiguracionSistema(
        tiposInactivos: tiposActivos == null
            ? tiposInactivos
            : TipoNotificacion.values.where((t) => !tiposActivos.contains(t)).toSet(),
        gamificacionActiva: gamificacionActiva ?? this.gamificacionActiva,
        exigirVerificacion: exigirVerificacion ?? this.exigirVerificacion,
      );
}
