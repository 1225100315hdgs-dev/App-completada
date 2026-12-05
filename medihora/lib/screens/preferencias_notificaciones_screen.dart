import 'package:flutter/material.dart';

import '../domain/entities/notificacion.dart';
import '../domain/value_objects/preferencias_notificacion.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Configuración personal de notificaciones. Solo afecta a la cuenta en sesión.
class PreferenciasNotificacionesScreen extends StatefulWidget {
  /// Crea [PreferenciasNotificacionesScreen] con los datos indicados.
  const PreferenciasNotificacionesScreen({super.key});

  @override
  State<PreferenciasNotificacionesScreen> createState() => _PreferenciasNotificacionesScreenState();
}

class _PreferenciasNotificacionesScreenState extends State<PreferenciasNotificacionesScreen> {
  PreferenciasNotificacion? _p;
  bool _guardando = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _p ??= AppScope.leer(context).preferencias;
  }

  void _cambiar(PreferenciasNotificacion p) => setState(() {
        _p = p;
        _error = p.validar();
      });

  Future<void> _guardar() async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    setState(() => _guardando = true);
    final error = await app.guardarPreferencias(_p!);
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error;
    });
    if (error == null) {
      final n = app.recordatoriosProgramados.length;
      mensajes.showSnackBar(SnackBar(
        content: Text(app.avisosEnDispositivo
            ? 'Preferencias guardadas. $n avisos programados en este dispositivo.'
            : 'Preferencias guardadas.'),
      ));
    }
  }

  String _hora(int minutos) {
    final h = minutos ~/ 60;
    final m = minutos % 60;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${m.toString().padLeft(2, '0')} ${h < 12 ? 'a.m.' : 'p.m.'}';
  }

  Future<int?> _elegirHora(int actual) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: actual ~/ 60, minute: actual % 60),
    );
    return t == null ? null : t.hour * 60 + t.minute;
  }

  Widget _seccion(String titulo, IconData icono, List<Widget> hijos) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: MediTarjeta(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icono, color: context.c.primario, size: 22),
                  const SizedBox(width: 8),
                  Text(titulo, style: Tema.subtitulo(tamano: 16.5)),
                ],
              ),
              const SizedBox(height: 4),
              ...hijos,
            ],
          ),
        ),
      );

  Widget _interruptor(String titulo, String? sub, bool valor, ValueChanged<bool>? alCambiar) => SwitchListTile(
        contentPadding: const EdgeInsets.only(right: 8),
        title: Text(titulo, style: Tema.cuerpo(tamano: 15.5).copyWith(fontWeight: FontWeight.w600)),
        subtitle: sub == null ? null : Text(sub, style: Tema.cuerpo(color: context.c.textoSuave, tamano: 13)),
        value: valor,
        onChanged: alCambiar,
      );

  Widget _minutos(String etiqueta, List<int> opciones, int valor, bool activo, ValueChanged<int> alCambiar,
          {String Function(int)? texto}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(0, 2, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: Tema.etiqueta(color: context.c.textoSuave)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final o in opciones)
                  ChoiceChip(
                    label: Text(texto?.call(o) ?? '$o min'),
                    selected: valor == o,
                    onSelected: activo ? (_) => alCambiar(o) : null,
                  ),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final p = _p!;
    final esPaciente = app.rol == RolUsuario.paciente;
    final on = p.activas;

    return MediPagina(
      ancho: 760,
      titulo: 'Configurar notificaciones',
      subtitulo: 'Solo cambia tus avisos, no los de otras personas',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Aparecer(
            child: MediTarjeta(
              degradado: c.degradado,
              padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Notificaciones', style: Tema.subtitulo(color: Colors.white, tamano: 18)),
                subtitle: Text(on ? 'Activadas' : 'Desactivadas: no recibirás ningún aviso',
                    style: Tema.cuerpo(color: Colors.white.withAlpha(220), tamano: 13.5)),
                value: on,
                activeThumbColor: Colors.white,
                onChanged: (v) => _cambiar(p.copiarCon(activas: v)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _seccion('Modo fácil y lectura', Icons.accessibility_new_rounded, [
            _interruptor('Modo fácil', 'Pantalla de inicio más sencilla, con botones y letra grandes.', p.modoFacil,
                (v) => _cambiar(p.copiarCon(modoFacil: v))),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 2, 8, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Tamaño de letra', style: Tema.etiqueta(color: c.textoSuave)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final e in PreferenciasNotificacion.opcionesEscala)
                    ChoiceChip(
                      label: Text(e == 1.0 ? 'Normal' : '${(e * 100).round()} %', textScaler: TextScaler.noScaling),
                      selected: p.escalaTexto == e,
                      onSelected: (_) => _cambiar(p.copiarCon(escalaTexto: e)),
                    ),
                ]),
                if (p.modoFacil && p.escalaTexto < 1.3)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('En modo fácil la letra se muestra al menos al 130 %.',
                        style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
                  ),
              ]),
            ),
            _interruptor('Leer en voz alta', 'Lee el aviso de cada medicina con la voz del teléfono.', p.leerEnVoz,
                (v) {
              _cambiar(p.copiarCon(leerEnVoz: v));
              if (v) Plataforma.leer('Listo. Te leeré los avisos de tus medicinas.');
            }),
          ]),
          _seccion('En este dispositivo', Icons.phonelink_ring_rounded, [
            _interruptor('Avisos en el celular o navegador', 'Llegan aunque la app esté cerrada.', p.push,
                on ? (v) => _cambiar(p.copiarCon(push: v)) : null),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 0, 8, 8),
              child: Row(
                children: [
                  Icon(
                    app.avisosEnDispositivo || app.pushDisponible
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded,
                    size: 18,
                    color: app.avisosEnDispositivo || app.pushDisponible ? c.verde : c.ambar,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      [
                        app.avisosEnDispositivo ? 'Recordatorios locales activos' : 'Recordatorios locales no disponibles',
                        app.pushDisponible ? 'push conectado' : 'push sin configurar',
                      ].join(' · '),
                      style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final ok = await app.activarNotificacionesDelDispositivo();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Permiso concedido. ${app.recordatoriosProgramados.length} avisos programados.'
                            : 'El sistema no concedió el permiso. Revísalo en los ajustes del dispositivo.'),
                      ));
                    },
                    child: const Text('Permitir'),
                  ),
                ],
              ),
            ),
          ]),
          if (esPaciente)
            _seccion('Recordatorios de medicamentos', Icons.medication_rounded, [
              _interruptor('Recordatorios', null, p.recordatorios,
                  on ? (v) => _cambiar(p.copiarCon(recordatorios: v)) : null),
              _minutos('Aviso previo (anticipación)', PreferenciasNotificacion.opcionesAnticipacion, p.minutosAntes,
                  on && p.recordatorios, (v) => _cambiar(p.copiarCon(minutosAntes: v)),
                  texto: (v) => v == 0 ? 'Sin aviso previo' : '$v min antes'),
              _interruptor('A la hora exacta', null, p.alHorario,
                  on && p.recordatorios ? (v) => _cambiar(p.copiarCon(alHorario: v)) : null),
              _interruptor('Si la dosis sigue pendiente', null, p.pendientes,
                  on && p.recordatorios ? (v) => _cambiar(p.copiarCon(pendientes: v)) : null),
              _minutos('Avisar después de', PreferenciasNotificacion.opcionesPendiente, p.minutosPendiente,
                  on && p.recordatorios && p.pendientes, (v) => _cambiar(p.copiarCon(minutosPendiente: v))),
              _interruptor('Segundo recordatorio', 'Si todavía no registras la dosis.', p.segundoRecordatorio,
                  on && p.recordatorios && p.pendientes ? (v) => _cambiar(p.copiarCon(segundoRecordatorio: v)) : null),
              _minutos('Segundo aviso después de', PreferenciasNotificacion.opcionesSegundo, p.minutosSegundo,
                  on && p.recordatorios && p.pendientes && p.segundoRecordatorio,
                  (v) => _cambiar(p.copiarCon(minutosSegundo: v))),
              _interruptor('Tratamientos por terminar o revisar', null, p.finTratamiento,
                  on ? (v) => _cambiar(p.copiarCon(finTratamiento: v)) : null),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 8, 8),
                child: Text(
                  'Los recordatorios solo avisan del horario que indicó tu profesional de salud. '
                  'Nunca sugieren dosis adicionales ni cambian tus horarios.',
                  style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5),
                ),
              ),
            ]),
          if (esPaciente)
            _seccion('Citas y farmacia', Icons.event_rounded, [
              _interruptor('Recordatorio de citas médicas', 'Un día antes y unas horas antes.', p.citas,
                  on ? (v) => _cambiar(p.copiarCon(citas: v)) : null),
              _interruptor('Medicinas por acabarse', 'Te avisa para que compres a tiempo.', p.existencias,
                  on ? (v) => _cambiar(p.copiarCon(existencias: v)) : null),
              _minutos('Avisar cuando queden', PreferenciasNotificacion.opcionesDiasExistencias,
                  p.diasAvisoExistencias, on && p.existencias, (v) => _cambiar(p.copiarCon(diasAvisoExistencias: v)),
                  texto: (d) => '$d días'),
            ]),
          if (esPaciente)
            _seccion('Recompensas y progreso', Icons.emoji_events_rounded, [
              _interruptor('Logros, niveles, puntos y retos', null, p.recompensas,
                  on ? (v) => _cambiar(p.copiarCon(recompensas: v)) : null),
            ]),
          if (!esPaciente || app.misProfesionales.isNotEmpty || app.cuidadores.isNotEmpty)
            _seccion('Seguimiento', Icons.family_restroom_rounded, [
              _interruptor(
                esPaciente ? 'Observaciones de profesionales' : 'Alertas y avisos de seguimiento',
                esPaciente ? null : 'Dosis pendientes, incidencias, revisiones y reportes de tus pacientes.',
                p.seguimientoFamiliar,
                on ? (v) => _cambiar(p.copiarCon(seguimientoFamiliar: v)) : null,
              ),
            ]),
          _seccion('Horario de silencio', Icons.bedtime_rounded, [
            _interruptor('Silenciar avisos', 'Los avisos esperan a que termine el silencio.', p.silencio,
                on ? (v) => _cambiar(p.copiarCon(silencio: v)) : null),
            if (p.silencio) ...[
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.nightlight_round),
                        label: Text('Desde ${_hora(p.silencioInicio)}'),
                        onPressed: () async {
                          final m = await _elegirHora(p.silencioInicio);
                          if (m != null) _cambiar(p.copiarCon(silencioInicio: m));
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.wb_sunny_rounded),
                        label: Text('Hasta ${_hora(p.silencioFin)}'),
                        onPressed: () async {
                          final m = await _elegirHora(p.silencioFin);
                          if (m != null) _cambiar(p.copiarCon(silencioFin: m));
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (esPaciente)
                _interruptor(
                  'Recordatorios de medicamentos sin sonido',
                  'Durante el silencio llegan sin sonido (nunca se omiten).',
                  p.silenciarMedicamentos,
                  (v) => _cambiar(p.copiarCon(silenciarMedicamentos: v)),
                ),
            ],
          ]),
          _seccion('Tipos de aviso', Icons.category_rounded, [
            for (final t in TipoNotificacion.values)
              if (_aplica(t, app.rol))
                CheckboxListTile(
                  contentPadding: const EdgeInsets.only(right: 8),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(t.etiqueta),
                  value: !p.tiposDesactivados.contains(t),
                  onChanged: on
                      ? (v) {
                          final set = {...p.tiposDesactivados};
                          (v ?? false) ? set.remove(t) : set.add(t);
                          _cambiar(p.copiarCon(tiposDesactivados: set));
                        }
                      : null,
                ),
          ]),
          if (_error != null) MensajeError(_error!),
          BotonPrimario(
            texto: _guardando ? 'Guardando...' : 'Guardar preferencias',
            icono: Icons.save_rounded,
            onPressed: _guardando || _error != null ? null : _guardar,
          ),
          if (esPaciente && app.recordatoriosProgramados.isNotEmpty) ...[
            const SeccionTitulo('Próximos avisos en este dispositivo', icono: Icons.schedule_send_rounded),
            MediTarjeta(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final r in app.recordatoriosProgramados.take(6))
                    ListTile(
                      dense: true,
                      leading: Icon(r.silencioso ? Icons.notifications_off_outlined : Icons.alarm_rounded,
                          color: c.primario),
                      title: Text(r.mensaje),
                      subtitle: Text(
                          '${r.fecha.day.toString().padLeft(2, '0')}/${r.fecha.month.toString().padLeft(2, '0')} '
                          '${_hora(r.fecha.hour * 60 + r.fecha.minute)}'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _aplica(TipoNotificacion t, RolUsuario? rol) {
    switch (rol) {
      case RolUsuario.paciente:
        return t != TipoNotificacion.alertaCuidador && t != TipoNotificacion.reporte && t != TipoNotificacion.incidencia;
      case RolUsuario.cuidador:
        return const {
          TipoNotificacion.alertaCuidador,
          TipoNotificacion.confirmacion,
          TipoNotificacion.avance,
          TipoNotificacion.tratamiento,
          TipoNotificacion.incidencia,
          TipoNotificacion.sistema,
        }.contains(t);
      case RolUsuario.profesional:
        return const {
          TipoNotificacion.tratamiento,
          TipoNotificacion.incidencia,
          TipoNotificacion.reporte,
          TipoNotificacion.sistema,
        }.contains(t);
      default:
        return t == TipoNotificacion.sistema;
    }
  }
}
