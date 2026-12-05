import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/entities/notificacion.dart';
import '../presentation/app_scope.dart';
import '../presentation/notificaciones_rutas.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';
import 'rutas.dart';

/// NOTIFICACIONES: recientes, sin leer y leídas; filtros por categoría; agrupadas por día;
/// marcar una o todas como leídas y abrir la pantalla relacionada.
class NotificacionesScreen extends StatefulWidget {
  /// Crea [NotificacionesScreen] con los datos indicados.
  const NotificacionesScreen({super.key, this.enPestana = false});

  /// Se muestra como pestaña (sin flecha de volver).
  final bool enPestana;

  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

enum _Vista { recientes, sinLeer, leidas }

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  _Vista _vista = _Vista.recientes;
  CategoriaNotificacion? _categoria;

  static ({IconData icono, Color color, Color fondo}) estilo(BuildContext context, TipoNotificacion t) {
    final c = context.c;
    switch (t) {
      case TipoNotificacion.recordatorio:
        return (icono: Icons.alarm_rounded, color: c.primario, fondo: c.primarioSuave);
      case TipoNotificacion.dosisPendiente:
        return (icono: Icons.schedule_rounded, color: c.ambar, fondo: c.ambarSuave);
      case TipoNotificacion.confirmacion:
        return (icono: Icons.task_alt_rounded, color: c.verde, fondo: c.verdeSuave);
      case TipoNotificacion.logro:
        return (icono: Icons.emoji_events_rounded, color: c.violeta, fondo: c.violetaSuave);
      case TipoNotificacion.avance:
        return (icono: Icons.trending_up_rounded, color: c.oro, fondo: c.oroSuave);
      case TipoNotificacion.alertaCuidador:
        return (icono: Icons.crisis_alert_rounded, color: c.rojo, fondo: c.rojoSuave);
      case TipoNotificacion.observacion:
        return (icono: Icons.sticky_note_2_rounded, color: c.violeta, fondo: c.violetaSuave);
      case TipoNotificacion.sistema:
        return (icono: Icons.info_rounded, color: c.azul, fondo: c.azulSuave);
      case TipoNotificacion.tratamiento:
        return (icono: Icons.event_repeat_rounded, color: c.azul, fondo: c.azulSuave);
      case TipoNotificacion.incidencia:
        return (icono: Icons.report_problem_rounded, color: c.rojo, fondo: c.rojoSuave);
      case TipoNotificacion.reporte:
        return (icono: Icons.summarize_rounded, color: c.primario, fondo: c.primarioSuave);
      case TipoNotificacion.cita:
        return (icono: Icons.event_available_rounded, color: c.azul, fondo: c.azulSuave);
      case TipoNotificacion.existencias:
        return (icono: Icons.inventory_2_rounded, color: c.ambar, fondo: c.ambarSuave);
      case TipoNotificacion.propuesta:
        return (icono: Icons.rule_rounded, color: c.violeta, fondo: c.violetaSuave);
      case TipoNotificacion.anuncio:
        return (icono: Icons.campaign_rounded, color: c.primario, fondo: c.primarioSuave);
    }
  }

  String _grupo(DateTime f, DateTime ahora) {
    if (mismoDia(f, ahora)) return 'Hoy';
    if (mismoDia(f, ahora.subtract(const Duration(days: 1)))) return 'Ayer';
    if (ahora.difference(f).inDays < 7) return 'Esta semana';
    return 'Anteriores';
  }

  String _hora(DateTime f, DateTime ahora) {
    final d = ahora.difference(f);
    if (d.inMinutes < 1) return 'Ahora';
    if (d.inMinutes < 60) return 'Hace ${d.inMinutes} min';
    final h = formatoHora12(f.hour, f.minute);
    return mismoDia(f, ahora) ? h : '${formatoFecha(f)} · $h';
  }

  void _abrir(Notificacion n) {
    final app = AppScope.leer(context);
    if (!n.leida) app.marcarNotificacionesLeidas([n.id]);
    final destino = destinoDeNotificacion(n.tipo, n.referenciaId, app.rol);
    if (destino != null) Navigator.of(context).pushNamed(destino.ruta, arguments: destino.argumento);
  }

  Widget _tarjeta(Notificacion n, DateTime ahora, int orden) {
    final c = context.c;
    final e = estilo(context, n.tipo);
    final colorPrioridad = n.prioridad == PrioridadNotificacion.alta
        ? c.rojo
        : n.prioridad == PrioridadNotificacion.normal
            ? c.primario
            : c.borde;
    return Aparecer(
      orden: orden,
      child: AnimatedOpacity(
        duration: Tema.rapida,
        opacity: n.leida ? 0.78 : 1,
        child: MediTarjeta(
          onTap: () => _abrir(n),
          padding: EdgeInsets.zero,
          color: n.leida ? null : e.fondo.withAlpha(context.esOscuro ? 90 : 110),
          bordeColor: n.leida ? null : e.color.withAlpha(80),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: n.leida ? Colors.transparent : colorPrioridad,
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(22)),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(color: e.fondo, borderRadius: BorderRadius.circular(13)),
                          child: Icon(e.icono, color: e.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n.titulo,
                                  style: Tema.subtitulo(tamano: 15.5).copyWith(
                                      fontWeight: n.leida ? FontWeight.w600 : FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(n.mensaje, style: Tema.cuerpo(tamano: 14)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Pastilla(texto: n.tipo.etiqueta, color: e.color, fondo: e.fondo),
                                  Text(_hora(n.fecha, ahora),
                                      style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (!n.leida)
                          IconButton(
                            tooltip: 'Marcar como leída',
                            onPressed: () => AppScope.leer(context).marcarNotificacionesLeidas([n.id]),
                            icon: Icon(Icons.mark_email_read_outlined, color: c.textoSuave),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Icon(Icons.done_all_rounded, size: 18, color: c.textoSuave),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final todas = app.misNotificaciones;
    final sinLeer = todas.where((n) => !n.leida).length;
    var lista = switch (_vista) {
      _Vista.recientes => todas,
      _Vista.sinLeer => todas.where((n) => !n.leida).toList(),
      _Vista.leidas => todas.where((n) => n.leida).toList(),
    };
    if (_categoria != null) lista = lista.where((n) => n.categoria == _categoria).toList();

    final filas = <Widget>[];
    String? grupoActual;
    for (var i = 0; i < lista.length; i++) {
      final g = _grupo(lista[i].fecha, app.ahora);
      if (g != grupoActual) {
        grupoActual = g;
        filas.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Text(g.toUpperCase(), style: Tema.etiqueta(color: c.textoSuave, tamano: 12)),
        ));
      }
      filas.add(Padding(padding: const EdgeInsets.only(bottom: 10), child: _tarjeta(lista[i], app.ahora, i)));
    }

    return MediPagina(
      ancho: 900,
      titulo: 'Notificaciones',
      subtitulo: sinLeer == 0 ? 'Estás al día' : '$sinLeer sin leer',
      accionSuperior: widget.enPestana ? null : const BotonVolver(),
      acciones: [
        if (sinLeer > 0)
          IconButton(
            tooltip: 'Marcar todas como leídas',
            onPressed: () => app.marcarNotificacionesLeidas(),
            icon: const Icon(Icons.done_all_rounded),
          ),
        IconButton(
          tooltip: 'Configurar notificaciones',
          onPressed: () => Navigator.of(context).pushNamed(rutaPreferenciasNotificaciones),
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<_Vista>(
            segments: [
              const ButtonSegment(value: _Vista.recientes, label: Text('Recientes'), icon: Icon(Icons.history_rounded)),
              ButtonSegment(
                value: _Vista.sinLeer,
                label: Text('Sin leer ($sinLeer)'),
                icon: const Icon(Icons.mark_email_unread_outlined),
              ),
              const ButtonSegment(value: _Vista.leidas, label: Text('Leídas'), icon: Icon(Icons.drafts_outlined)),
            ],
            selected: {_vista},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => _vista = v.first),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Todas'),
                  selected: _categoria == null,
                  onSelected: (_) => setState(() => _categoria = null),
                ),
                for (final cat in CategoriaNotificacion.values)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(cat.etiqueta),
                      selected: _categoria == cat,
                      onSelected: (_) => setState(() => _categoria = _categoria == cat ? null : cat),
                    ),
                  ),
              ],
            ),
          ),
          if (!app.avisosEnDispositivo && !app.pushDisponible)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: MediTarjeta(
                color: c.azulSuave,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.phonelink_ring_rounded, color: c.azul),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Activa los avisos en este dispositivo para recibirlos con la app cerrada.',
                          style: Tema.cuerpo(tamano: 13.5)),
                    ),
                    TextButton(
                      onPressed: () => app.activarNotificacionesDelDispositivo(),
                      child: const Text('Activar'),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          Expanded(
            child: lista.isEmpty
                ? EstadoVacio(
                    icono: Icons.notifications_off_outlined,
                    titulo: _vista == _Vista.sinLeer ? 'No tienes pendientes por leer' : 'No hay notificaciones',
                    mensaje: 'Aquí verás recordatorios, confirmaciones, logros y avisos de seguimiento.',
                  )
                : RefreshIndicator(
                    onRefresh: app.recargarDatos,
                    child: ListView(padding: const EdgeInsets.only(bottom: 24), children: filas),
                  ),
          ),
        ],
      ),
    );
  }
}
