import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/entities/medicamento.dart';
import '../domain/entities/toma_detalle.dart';
import '../domain/value_objects/estados.dart';
import '../domain/value_objects/resumen_agua.dart';
import '../presentation/app_scope.dart';
import '../presentation/app_state.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/encabezado.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/reporte_seguimiento.dart';
import '../presentation/widgets/shell_navegacion.dart';
import '../presentation/widgets/tarjeta_agua.dart';
import '../presentation/widgets/ui_kit.dart';
import 'rutas.dart';

/// Panel del PACIENTE ("Hoy"): avance del día, puntos, la siguiente toma bien
/// visible, la agenda del día con colores por estado y accesos rápidos.
class PrincipalScreen extends StatefulWidget {
  /// Crea [PrincipalScreen] con los datos indicados.
  const PrincipalScreen({super.key});

  @override
  State<PrincipalScreen> createState() => _PrincipalScreenState();
}

class _PrincipalScreenState extends State<PrincipalScreen> {
  late final AppState _app;

  @override
  void initState() {
    super.initState();
    _app = AppScope.leer(context);
    _app.listoParaAvisos(true);
  }

  @override
  void dispose() {
    _app.listoParaAvisos(false);
    super.dispose();
  }

  /// RN-21: confirma la toma igual que "Ya lo tomé" del aviso.
  Future<void> _confirmar(TomaDetalle d) async {
    final app = AppScope.leer(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await app.confirmarToma(d.toma.id, OrigenConfirmacion.lista);
    if (!ok) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(app.gamificacionActiva
              ? '¡Muy bien! Dosis registrada. +${_puntosDe(d)} puntos'
              : '¡Muy bien! Dosis registrada.'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: '+ Vaso de agua',
            onPressed: () => app.registrarAgua(vasoMl, conMedicina: true),
          ),
        ),
      );
  }

  int _puntosDe(TomaDetalle d) {
    final diferencia = _app.ahora.difference(d.toma.fechaHoraProgramada).abs();
    return diferencia <= const Duration(minutes: 30) ? 15 : 10;
  }

  /// No se borra: se desactiva para conservar el historial de tomas.
  Future<void> _desactivar(Medicamento m) async {
    final app = AppScope.leer(context);
    final ok = await confirmar(
      context,
      titulo: 'Desactivar medicina',
      mensaje: '¿Quieres desactivar ${m.nombre}? Dejará de generar tomas y avisos, '
          'y tu historial se conserva.',
      boton: 'Desactivar',
      peligro: true,
    );
    if (ok) await app.desactivarMedicamento(m.id);
  }

  bool _esProxima(TomaDetalle d) =>
      d.toma.estado == EstadoToma.pendiente && d.toma.fechaHoraProgramada.isAfter(_app.ahora);

  // ---------------- Tarjeta principal ----------------

  Widget _hero(List<TomaDetalle> tomas) {
    final app = AppScope.of(context);
    final tomadas = tomas.where((t) => t.toma.estado == EstadoToma.tomada).length;
    final total = tomas.length;
    final completo = total > 0 && tomadas == total;
    final racha = app.racha.dias;
    final p = app.progreso;
    final shell = ShellScope.maybeOf(context);
    return TarjetaHero(
      child: Row(
        children: [
          AnilloProgreso(
            valor: total == 0 ? 0 : tomadas / total,
            tamano: 104,
            grosor: 11,
            color: Colors.white,
            fondo: Colors.white.withAlpha(60),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$tomadas/$total', style: Tema.titulo(color: Colors.white, tamano: 26)),
                Text('hoy', style: Tema.cuerpo(color: Colors.white.withAlpha(220), tamano: 13)),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  total == 0
                      ? 'Sin tomas hoy'
                      : completo
                          ? '¡Día completo!'
                          : 'Tu avance de hoy',
                  style: Tema.subtitulo(color: Colors.white, tamano: 20),
                ),
                const SizedBox(height: 4),
                Text(
                  total == 0
                      ? 'Agrega tus medicinas para empezar.'
                      : completo
                          ? 'Cumpliste con todas tus tomas.'
                          : 'Llevas $tomadas de $total tomas registradas.',
                  style: Tema.cuerpo(color: Colors.white.withAlpha(230), tamano: 14.5),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Pastilla(
                      icono: Icons.local_fire_department_rounded,
                      texto: racha == 1 ? '1 día seguido' : '$racha días seguidos',
                    ),
                    if (app.gamificacionActiva)
                      GestureDetector(
                        onTap: () => shell?.irA(2),
                        child: Pastilla(
                          icono: Icons.bolt_rounded,
                          texto: '${p.puntos} pts · Nivel ${p.nivel.numero}',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Siguiente toma ----------------

  Widget _siguiente(TomaDetalle d) {
    final c = context.c;
    final m = d.medicamento;
    final hora = d.toma.fechaHoraProgramada;
    final proxima = _esProxima(d);
    final estilo = estiloDosis(context, d.toma.estado, proxima: proxima);
    final faltan = hora.difference(_app.ahora);
    return MediTarjeta(
      bordeColor: estilo.color.withAlpha(120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pastilla(
                texto: proxima ? 'Siguiente toma' : 'Toma pendiente',
                icono: proxima ? Icons.upcoming_rounded : Icons.notification_important_rounded,
                color: estilo.color,
                fondo: estilo.fondo,
              ),
              const Spacer(),
              if (proxima)
                Text(
                  faltan.inMinutes < 60
                      ? 'en ${faltan.inMinutes + 1} min'
                      : 'en ${faltan.inHours} h ${faltan.inMinutes % 60} min',
                  style: Tema.etiqueta(color: c.textoSuave),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: c.degradado,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.medication_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(formatoHora12(hora.hour, hora.minute),
                        style: Tema.titulo(tamano: 30, color: estilo.color)),
                    Text(m.nombre, style: Tema.subtitulo(tamano: 21)),
                    Text('${m.dosis.texto} · ${m.horario.descripcionFrecuencia}',
                        style: Tema.cuerpo(color: c.textoSuave, tamano: 14.5)),
                    DetallesMedicina(medicamento: m, tamano: 14),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          BotonExito(texto: 'Ya lo tomé', onPressed: () => _confirmar(d)),
          if (_app.preferencias.leerEnVoz) ...[
            const SizedBox(height: 6),
            Center(
              child: TextButton.icon(
                onPressed: () => Plataforma.leer(
                    'A las ${formatoHora12(hora.hour, hora.minute)} toca ${m.nombre}, ${m.dosis.texto}.'),
                icon: const Icon(Icons.volume_up_rounded),
                label: const Text('Leer en voz alta'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------- Agenda del día ----------------

  Widget _fila(TomaDetalle d, {required bool ultima}) {
    final c = context.c;
    final m = d.medicamento;
    final estado = d.toma.estado;
    final proxima = _esProxima(d);
    final estilo = estiloDosis(context, estado, proxima: proxima);
    final aviso = estado == EstadoToma.pendiente ? _app.proximoAviso(d.toma.id) : null;
    final pospuesta = _app.vecesPospuesta(d.toma.id);
    final hora = d.toma.fechaHoraProgramada;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(formatoHora12(hora.hour, hora.minute).replaceAll(' ', '\n'),
                  style: Tema.etiqueta(color: c.textoSuave, tamano: 13)),
            ),
          ),
          SizedBox(
            width: 26,
            child: Column(
              children: [
                const SizedBox(height: 16),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: estilo.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: estilo.fondo, width: 3),
                  ),
                ),
                if (!ultima) Expanded(child: Container(width: 2, color: c.borde)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MediTarjeta(
                padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: estilo.fondo,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(estilo.icono, color: estilo.color, size: 23),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.nombre, style: Tema.subtitulo(tamano: 17)),
                              Text(m.dosis.texto,
                                  style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                            ],
                          ),
                        ),
                        EstadoChip(estado: estado, proxima: proxima),
                        PopupMenuButton<String>(
                          tooltip: 'Más opciones',
                          icon: Icon(Icons.more_vert_rounded, color: c.textoSuave),
                          onSelected: (op) {
                            if (op == 'detalle') {
                              Navigator.of(context).pushNamed(rutaDetalleMedicamento, arguments: m.id);
                            } else {
                              _desactivar(m);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem<String>(
                              value: 'detalle',
                              child: Row(
                                children: [
                                  Icon(Icons.info_outline_rounded),
                                  SizedBox(width: 10),
                                  Text('Ver detalle'),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'desactivar',
                              child: Row(
                                children: [
                                  Icon(Icons.pause_circle_outline_rounded, color: c.rojo),
                                  const SizedBox(width: 10),
                                  Text('Desactivar', style: TextStyle(color: c.rojo)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (aviso != null || pospuesta > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, right: 10),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            if (aviso != null)
                              _dato(Icons.notifications_none_rounded,
                                  'Próximo aviso: ${formatoHora12(aviso.hour, aviso.minute)}', c.textoSuave),
                            if (pospuesta > 0)
                              _dato(Icons.snooze_rounded,
                                  pospuesta == 1 ? 'Pospuesta 1 vez' : 'Pospuesta $pospuesta veces', c.ambar),
                          ],
                        ),
                      ),
                    if (estado == EstadoToma.pendiente && !proxima)
                      Padding(
                        padding: const EdgeInsets.only(top: 10, right: 10),
                        child: SizedBox(
                          height: 46,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: c.verde,
                              foregroundColor: c.sobreVerde,
                              minimumSize: const Size.fromHeight(46),
                            ),
                            onPressed: () => _confirmar(d),
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Ya lo tomé'),
                          ),
                        ),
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

  Widget _dato(IconData icono, String texto, Color color) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: color),
          const SizedBox(width: 5),
          Text(texto, style: Tema.cuerpo(color: color, tamano: 13)),
        ],
      );

  // ---------------- Accesos rápidos ----------------

  Widget _accesos(BuildContext context) {
    final c = context.c;
    final shell = ShellScope.maybeOf(context);
    final nav = Navigator.of(context);
    Widget acceso(IconData icono, String titulo, Color color, VoidCallback onTap) => MediTarjeta(
          onTap: onTap,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withAlpha(context.esOscuro ? 50 : 26),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icono, color: color, size: 22),
              ),
              const SizedBox(height: 10),
              Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: Tema.subtitulo(tamano: 15)),
            ],
          ),
        );
    final facil = AppScope.of(context).preferencias.modoFacil;
    if (facil) {
      // Modo fácil: pocos botones, grandes.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SeccionTitulo('Accesos', icono: Icons.grid_view_rounded),
          Cuadricula(
            anchoMinimo: 220,
            children: [
              acceso(Icons.event_note_rounded, 'Agenda', c.primario, () => nav.pushNamed(rutaAgendaTomas)),
              acceso(Icons.mic_rounded, 'Asistente de voz', c.violeta, () => nav.pushNamed(rutaAsistenteVoz)),
              acceso(Icons.fact_check_rounded, '¿Ya me lo tomé?', c.verde, () => nav.pushNamed(rutaYaTome)),
              acceso(Icons.emergency_rounded, 'Emergencia', c.rojo, () => nav.pushNamed(rutaTarjetaEmergencia)),
              acceso(Icons.document_scanner_rounded, 'Escanear receta', c.primario,
                  () => nav.pushNamed(rutaEscanearReceta)),
              acceso(Icons.event_rounded, 'Mis citas', c.azul, () => nav.pushNamed(rutaCitas)),
              acceso(Icons.local_pharmacy_rounded, 'Farmacia', c.verde, () => nav.pushNamed(rutaFarmacia)),
              acceso(Icons.family_restroom_rounded, 'Cuidadores', c.violeta, () => nav.pushNamed(rutaCuidadores)),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SeccionTitulo('Accesos rápidos', icono: Icons.grid_view_rounded),
        Cuadricula(
          anchoMinimo: 140,
          children: [
            acceso(Icons.event_note_rounded, 'Agenda', c.primario, () => nav.pushNamed(rutaAgendaTomas)),
            acceso(Icons.mic_rounded, 'Asistente de voz', c.violeta, () => nav.pushNamed(rutaAsistenteVoz)),
            acceso(Icons.fact_check_rounded, '¿Ya me lo tomé?', c.verde, () => nav.pushNamed(rutaYaTome)),
            acceso(Icons.emergency_rounded, 'Emergencia', c.rojo, () => nav.pushNamed(rutaTarjetaEmergencia)),
            acceso(Icons.document_scanner_rounded, 'Escanear receta', c.primario,
                () => nav.pushNamed(rutaEscanearReceta)),
            acceso(Icons.event_rounded, 'Citas médicas', c.azul, () => nav.pushNamed(rutaCitas)),
            acceso(Icons.question_answer_rounded, 'Preguntas al médico', c.azul,
                () => nav.pushNamed(rutaPreguntasMedico)),
            acceso(Icons.monitor_heart_rounded, 'Diario de salud', c.rojo, () => nav.pushNamed(rutaDiarioSalud)),
            acceso(Icons.local_pharmacy_rounded, 'Farmacia', c.verde, () => nav.pushNamed(rutaFarmacia)),
            acceso(Icons.grid_on_rounded, 'Mi pastillero', c.ambar, () => nav.pushNamed(rutaPastillero)),
            acceso(Icons.luggage_rounded, 'Viaje', c.azul, () => nav.pushNamed(rutaViaje)),
            acceso(Icons.rate_review_rounded, 'Propuestas', c.violeta, () => nav.pushNamed(rutaPropuestas)),
            acceso(Icons.sticky_note_2_rounded, 'Notas de cuidado', c.oro, () => nav.pushNamed(rutaNotasCuidado)),
            acceso(Icons.emoji_events_rounded, 'Mi progreso', c.violeta, () => shell?.irA(2)),
            acceso(Icons.water_drop_rounded, 'Agua', c.azul, () => nav.pushNamed(rutaAgua)),
            acceso(Icons.restaurant_rounded, 'Comidas', c.oro, () => nav.pushNamed(rutaComidas)),
            acceso(Icons.notifications_active_rounded, 'Recordatorios', c.primario,
                () => nav.pushNamed(rutaRecordatorios)),
            acceso(Icons.family_restroom_rounded, 'Cuidadores', c.verde, () => nav.pushNamed(rutaCuidadores)),
            acceso(Icons.medical_services_rounded, 'Profesionales', c.violeta,
                () => nav.pushNamed(rutaProfesionales)),
            acceso(Icons.campaign_rounded, 'Alertas enviadas', c.rojo, () => nav.pushNamed(rutaAlertas)),
            acceso(Icons.report_problem_rounded, 'Reportar incidencia', c.ambar,
                () => mostrarReporteSeguimiento(context)),
            acceso(Icons.tune_rounded, 'Ajustes de avisos', c.azul,
                () => nav.pushNamed(rutaPreferenciasNotificaciones)),
          ],
        ),
      ],
    );
  }

  Widget _observacion() {
    final app = AppScope.of(context);
    final obs = app.misObservaciones;
    if (obs.isEmpty) return const SizedBox.shrink();
    final c = context.c;
    final o = obs.first;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: MediTarjeta(
        color: c.violetaSuave,
        bordeColor: c.violeta.withAlpha(70),
        onTap: () => Navigator.of(context).pushNamed(rutaProfesionales),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.sticky_note_2_rounded, color: c.violeta),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Observación de ${app.nombreDeUsuario(o.profesionalId)}',
                      style: Tema.subtitulo(tamano: 15, color: c.violeta)),
                  const SizedBox(height: 4),
                  Text(o.texto,
                      maxLines: 3, overflow: TextOverflow.ellipsis, style: Tema.cuerpo(tamano: 14.5)),
                  const SizedBox(height: 4),
                  Text(formatoFecha(o.fecha), style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avisos(AppState app) {
    final c = context.c;
    final poca = app.porAcabarse;
    final propuestas = app.misPropuestasPendientes;
    final citas = app.proximasCitas;
    final cita = citas.isEmpty ? null : citas.first;
    return Column(
      children: [
        if (app.zonaCambio)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: MediTarjeta(
              color: c.ambarSuave,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tu zona horaria cambió a ${app.zonaDelDispositivo}. Las tomas se '
                    'programan con la hora de tu teléfono.',
                    style: Tema.cuerpo(tamano: 15),
                  ),
                  const SizedBox(height: 8),
                  BotonSecundario(
                    texto: 'Entendido, usar esta zona',
                    icono: Icons.check_rounded,
                    onPressed: app.actualizarZona,
                  ),
                ],
              ),
            ),
          ),
        if (poca.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MediTarjeta(
              color: c.ambarSuave,
              bordeColor: c.ambar.withAlpha(80),
              padding: const EdgeInsets.all(14),
              onTap: () => Navigator.of(context).pushNamed(rutaFarmacia),
              child: Row(
                children: [
                  Icon(Icons.inventory_2_outlined, color: c.ambar),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      poca.length == 1
                          ? _textoExistencias(poca.first.medicamento.nombre, poca.first.dias)
                          : 'Se te están acabando ${poca.length} medicinas. Toca para ver tu lista de farmacia.',
                      style: Tema.cuerpo(tamano: 15),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.ambar),
                ],
              ),
            ),
          ),
        if (propuestas.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MediTarjeta(
              color: c.violetaSuave,
              bordeColor: c.violeta.withAlpha(80),
              padding: const EdgeInsets.all(14),
              onTap: () => Navigator.of(context).pushNamed(rutaPropuestas),
              child: Row(
                children: [
                  Icon(Icons.rate_review_rounded, color: c.violeta),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      propuestas.length == 1
                          ? 'Tu profesional te propuso un cambio en tu tratamiento. Revísalo y decide.'
                          : 'Tienes ${propuestas.length} propuestas de cambio por revisar.',
                      style: Tema.cuerpo(tamano: 15),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.violeta),
                ],
              ),
            ),
          ),
        if (cita != null && cita.fecha.difference(app.ahora) <= const Duration(days: 2))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MediTarjeta(
              color: c.azulSuave,
              bordeColor: c.azul.withAlpha(80),
              padding: const EdgeInsets.all(14),
              onTap: () => Navigator.of(context).pushNamed(rutaCitas),
              child: Row(
                children: [
                  Icon(Icons.event_rounded, color: c.azul),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Cita próxima: ${cita.motivo} · ${fechaHoraTexto(cita.fecha)}',
                        style: Tema.cuerpo(tamano: 15)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _cuandoTexto(DateTime f, DateTime ahora) {
    final hora = formatoHora12(f.hour, f.minute);
    if (mismoDia(f, ahora)) return 'hoy a las $hora';
    if (mismoDia(f, ahora.add(const Duration(days: 1)))) return 'mañana a las $hora';
    return 'el ${formatoFecha(f)} a las $hora';
  }

  String _textoExistencias(String nombre, double? dias) {
    if (dias == null || dias < 1) return 'Casi no te queda $nombre. Reabastece pronto.';
    final n = dias.floor();
    return 'Te queda $nombre para unos $n ${n == 1 ? 'día' : 'días'}.';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final tomas = [...app.tomasDe(app.ahora)]..sort((a, b) {
        final ha = a.toma.fechaHoraProgramada;
        final hb = b.toma.fechaHoraProgramada;
        return (ha.hour * 60 + ha.minute).compareTo(hb.hour * 60 + hb.minute);
      });
    final pendientes = tomas.where((t) => t.toma.estado == EstadoToma.pendiente).toList();
    final idsHoy = {for (final t in tomas) t.medicamento.id};
    // Medicinas que todavía no tienen toma hoy (p. ej. empiezan mañana).
    final despues = [
      for (final p in app.proximasProgramadas)
        if (!idsHoy.contains(p.medicamento.id)) p,
    ];
    final siguiente = pendientes.isEmpty ? null : pendientes.first;

    final izquierda = <Widget>[
      Aparecer(child: _hero(tomas)),
      const SizedBox(height: 16),
      if (siguiente != null) ...[
        Aparecer(orden: 1, child: _siguiente(siguiente)),
        const SizedBox(height: 8),
      ],
      SeccionTitulo(
        'Agenda de hoy',
        icono: Icons.schedule_rounded,
        accion: 'Ver todo',
        alPresionar: () => Navigator.of(context).pushNamed(rutaAgendaTomas),
      ),
      if (tomas.isEmpty && despues.isEmpty)
        const SizedBox(
          height: 240,
          child: EstadoVacio(
            icono: Icons.medication_outlined,
            titulo: 'Aún no hay tomas para hoy',
            mensaje: 'Toca «Agregar medicina» para empezar.',
          ),
        )
      else if (tomas.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('Hoy ya no tienes tomas pendientes.', style: Tema.cuerpo(color: c.textoSuave)),
        )
      else ...[
        const LeyendaDosis(),
        const SizedBox(height: 12),
        for (var i = 0; i < tomas.length; i++)
          Aparecer(orden: i + 2, child: _fila(tomas[i], ultima: i == tomas.length - 1)),
      ],
      if (despues.isNotEmpty) ...[
        const SeccionTitulo('Próximamente', icono: Icons.upcoming_rounded),
        for (final p in despues)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MediTarjeta(
              color: c.azulSuave,
              bordeColor: c.azul.withAlpha(60),
              padding: const EdgeInsets.all(14),
              onTap: () => Navigator.of(context).pushNamed(rutaDetalleMedicamento, arguments: p.medicamento.id),
              child: Row(children: [
                Icon(Icons.schedule_rounded, color: c.azul),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.medicamento.nombre, style: Tema.subtitulo(tamano: 16)),
                    Text(
                      '${p.medicamento.dosis.texto} · primera toma ${_cuandoTexto(p.cuando, app.ahora)}',
                      style: Tema.cuerpo(color: c.textoSuave, tamano: 14),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
      ],
    ];
    final derecha = <Widget>[
      if (context.ancho >= 860) const SizedBox(height: 0) else const SizedBox(height: 8),
      const TarjetaAgua(),
      _observacion(),
      const SizedBox(height: 8),
      _accesos(context),
      const SizedBox(height: 10),
      Text(
        'MediHora te ayuda a llevar tu horario. No sustituye las indicaciones de tu profesional de salud.',
        style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
      ),
    ];

    return MediPagina(
      ancho: 1180,
      encabezado: const EncabezadoSaludo(),
      fab: MediFab(
        texto: 'Agregar medicina',
        onPressed: () => Navigator.of(context).pushNamed(rutaNuevaMedicina),
      ),
      child: RefreshIndicator(
        onRefresh: app.recargarDatos,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            _avisos(app),
            DosColumnas(izquierda: izquierda, derecha: derecha),
          ],
        ),
      ),
    );
  }
}
