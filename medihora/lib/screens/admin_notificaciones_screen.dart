import 'package:flutter/material.dart';

import '../domain/entities/notificacion.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Configuración global de notificaciones (administrador).
class AdminNotificacionesScreen extends StatelessWidget {
  /// Crea [AdminNotificacionesScreen] con los datos indicados.
  const AdminNotificacionesScreen({super.key});

  static const Map<TipoNotificacion, String> _descripciones = {
    TipoNotificacion.recordatorio: 'Aviso a la hora de cada toma.',
    TipoNotificacion.dosisPendiente: 'Aviso cuando una dosis sigue sin registrarse.',
    TipoNotificacion.confirmacion: 'Confirmación al registrar una dosis.',
    TipoNotificacion.logro: 'Insignias y recompensas desbloqueadas.',
    TipoNotificacion.avance: 'Niveles y retos cumplidos.',
    TipoNotificacion.alertaCuidador: 'Alertas a cuidadores con cuenta.',
    TipoNotificacion.observacion: 'Nuevas observaciones de profesionales.',
    TipoNotificacion.sistema: 'Mensajes de la cuenta y del sistema.',
    TipoNotificacion.tratamiento: 'Tratamientos por terminar, por revisar o actualizados.',
    TipoNotificacion.incidencia: 'Incidencias y solicitudes de revisión de pacientes.',
    TipoNotificacion.reporte: 'Reportes de seguimiento semanales para profesionales.',
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final conf = app.configuracion;
    return MediPagina(
      ancho: 800,
      titulo: 'Notificaciones',
      subtitulo: 'Qué avisos genera MediHora',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          MediTarjeta(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final t in TipoNotificacion.values)
                  SwitchListTile(
                    value: conf.activa(t),
                    title: Text(t.etiqueta, style: Tema.subtitulo(tamano: 15.5)),
                    subtitle: Text(_descripciones[t] ?? ''),
                    onChanged: (v) {
                      final tipos = {...conf.tiposActivos};
                      v ? tipos.add(t) : tipos.remove(t);
                      app.guardarConfiguracion(conf.copiarCon(tiposActivos: tipos));
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          MediTarjeta(
            color: c.campo,
            child: Text(
              'Las notificaciones nunca se duplican: cada aviso tiene una clave única por persona. '
              'Los avisos son discretos y no muestran el nombre del medicamento en la pantalla bloqueada.',
              style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}
