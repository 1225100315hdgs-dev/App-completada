import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/entities/medicamento.dart';
import '../domain/entities/propuesta_cambio.dart';
import '../domain/entities/solicitud_seguimiento.dart';
import '../domain/entities/toma_detalle.dart';
import '../domain/entities/usuario.dart';
import '../domain/value_objects/estados.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';
import 'rutas.dart';

/// Seguimiento de un paciente vinculado (solo lectura), para el CUIDADOR y el
/// PROFESIONAL autorizados: resumen, tratamientos, historial y observaciones.
/// Recibe como argumento el id del paciente. Si la cuenta no está autorizada,
/// no se muestra nada (la misma regla la aplica RLS en el servidor).
class SeguimientoPacienteScreen extends StatelessWidget {
  /// Crea [SeguimientoPacienteScreen] con los datos indicados.
  const SeguimientoPacienteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final id = ModalRoute.of(context)?.settings.arguments;
    final paciente = id is String ? app.pacientePorId(id) : null;
    if (paciente == null) {
      return const MediPagina(
        titulo: 'Seguimiento',
        accionSuperior: BotonVolver(),
        child: EstadoVacio(
          icono: Icons.lock_outline_rounded,
          titulo: 'Sin autorización',
          mensaje: 'Este paciente no te ha autorizado o retiró el acceso.',
        ),
      );
    }
    final esProfesional = app.usuario?.rol == RolUsuario.profesional;
    return DefaultTabController(
      length: 4,
      child: MediPagina(
        ancho: 1000,
        titulo: paciente.nombre,
        subtitulo: '${paciente.edadEn(app.ahora)} años · ${esProfesional ? 'Paciente autorizado' : 'Persona a tu cuidado'}',
        accionSuperior: const BotonVolver(),
        child: Column(
          children: [
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Resumen'),
                Tab(text: 'Tratamiento'),
                Tab(text: 'Historial'),
                Tab(text: 'Observaciones'),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                children: [
                  _Resumen(paciente: paciente),
                  _Tratamiento(paciente: paciente),
                  _Historial(paciente: paciente),
                  _Observaciones(paciente: paciente),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.paciente});

  final Usuario paciente;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final hoy = app.tomasDePaciente(paciente.id, dia: app.ahora);
    final semana = app.ultimosDiasDePaciente(paciente.id, 7);
    final mes = app.ultimosDiasDePaciente(paciente.id, 30);
    final p = app.progresoDePaciente(paciente.id);
    final c7 = app.cumplimientoDe(paciente.id);
    final c30 = app.cumplimientoDe(paciente.id, dias: 30);
    final tomadasMes = mes.fold<int>(0, (s, d) => s + d.tomadas);
    final omitidasMes = mes.fold<int>(0, (s, d) => s + d.omitidas);

    final esProfesional = app.usuario?.rol == RolUsuario.profesional;
    final esCuidador = app.usuario?.rol == RolUsuario.cuidador;
    final puedeRegistrar = esCuidador && app.puedeRegistrarTomasDe(paciente.id);
    final tel = paciente.telefono;
    final nav = Navigator.of(context);

    Future<void> registrar(TomaDetalle d) async {
      final ok = await confirmar(context,
          titulo: '¿Registrar esta dosis?',
          mensaje: 'Confirma que ${paciente.nombre} ya tomó ${d.medicamento.nombre} (${d.medicamento.dosis.texto}). '
              'Le avisaremos que la registraste tú.',
          boton: 'Sí, ya la tomó');
      if (!ok) return;
      final error = await app.registrarTomaComoCuidador(d.toma.id);
      if (context.mounted) avisar(context, error ?? 'Dosis registrada.');
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (esCuidador && tel != null) ...[
            FilledButton.tonalIcon(
                onPressed: () => Plataforma.llamar(tel), icon: const Icon(Icons.call_rounded), label: const Text('Llamar')),
            FilledButton.tonalIcon(
                onPressed: () => Plataforma.whatsapp(tel, mensaje: 'Hola ${paciente.nombre}, ¿cómo estás?'),
                icon: const Icon(Icons.chat_rounded),
                label: const Text('WhatsApp')),
          ],
          if (esCuidador)
            OutlinedButton.icon(
                onPressed: () => nav.pushNamed(rutaNotasCuidado, arguments: paciente.id),
                icon: const Icon(Icons.sticky_note_2_outlined),
                label: const Text('Notas de cuidado')),
          OutlinedButton.icon(
              onPressed: () => nav.pushNamed(rutaPatrones, arguments: paciente.id),
              icon: const Icon(Icons.insights_rounded),
              label: const Text('Patrones de cumplimiento')),
          if (app.puedeVerDiario(paciente.id))
            OutlinedButton.icon(
                onPressed: () => nav.pushNamed(rutaDiarioSalud, arguments: paciente.id),
                icon: const Icon(Icons.monitor_heart_outlined),
                label: const Text('Diario de salud')),
          if (esProfesional)
            OutlinedButton.icon(
                onPressed: () => nav.pushNamed(rutaExportarDatos, arguments: paciente.id),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Descargar PDF')),
        ]),
        const SizedBox(height: 14),
        Cuadricula(
          anchoMinimo: 150,
          children: [
            MediStat(icono: Icons.insights_rounded, valor: c7.round(), sufijo: '%', etiqueta: 'Cumplimiento 7 días'),
            MediStat(
              icono: Icons.calendar_month_rounded,
              valor: c30.round(),
              sufijo: '%',
              etiqueta: 'Cumplimiento 30 días',
              color: c.azul,
              fondo: c.azulSuave,
            ),
            MediStat(
              icono: Icons.task_alt_rounded,
              valor: tomadasMes,
              etiqueta: 'Dosis tomadas (30 días)',
              color: c.verde,
              fondo: c.verdeSuave,
            ),
            MediStat(
              icono: Icons.cancel_outlined,
              valor: omitidasMes,
              etiqueta: 'Dosis omitidas (30 días)',
              color: c.rojo,
              fondo: c.rojoSuave,
            ),
            if (p != null)
              MediStat(
                icono: Icons.local_fire_department_rounded,
                valor: p.rachaActual,
                etiqueta: 'Días seguidos',
                color: c.oro,
                fondo: c.oroSuave,
                detalle: 'Mejor racha: ${p.mejorRacha}',
              ),
            if (p != null && app.gamificacionActiva)
              MediStat(
                icono: Icons.emoji_events_rounded,
                valor: p.puntos,
                etiqueta: 'Puntos · nivel ${p.nivel.numero}',
                color: c.violeta,
                fondo: c.violetaSuave,
              ),
          ],
        ),
        const SeccionTitulo('Hoy', icono: Icons.today_rounded),
        if (hoy.isEmpty)
          Text('No tiene tomas programadas hoy.', style: Tema.cuerpo(color: c.textoSuave))
        else ...[
          const LeyendaDosis(),
          const SizedBox(height: 10),
          if (esCuidador && !puedeRegistrar)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Si ${paciente.nombre} te da permiso de «registrar dosis», podrás marcarlas desde aquí.',
                  style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
            ),
          for (final d in hoy)
            _FilaToma(
              detalle: d,
              ahora: app.ahora,
              onRegistrar: puedeRegistrar &&
                      d.toma.estado == EstadoToma.pendiente &&
                      !d.toma.fechaHoraProgramada.isAfter(app.ahora.add(const Duration(hours: 1)))
                  ? () => registrar(d)
                  : null,
            ),
        ],
        const SeccionTitulo('Últimos 7 días', icono: Icons.bar_chart_rounded),
        MediTarjeta(child: GraficaCumplimiento(dias: semana)),
        const SeccionTitulo('Últimos 30 días', icono: Icons.stacked_bar_chart_rounded),
        MediTarjeta(child: GraficaCumplimiento(dias: mes, alto: 110)),
      ],
    );
  }
}

class _FilaToma extends StatelessWidget {
  const _FilaToma({required this.detalle, required this.ahora, this.conFecha = false, this.onRegistrar});

  final TomaDetalle detalle;
  final VoidCallback? onRegistrar;
  final DateTime ahora;
  final bool conFecha;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = detalle.toma;
    final proxima = t.estado == EstadoToma.pendiente && t.fechaHoraProgramada.isAfter(ahora);
    final e = estiloDosis(context, t.estado, proxima: proxima);
    final confirmada = t.fechaHoraConfirmacion;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MediTarjeta(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: e.fondo, borderRadius: BorderRadius.circular(12)),
              child: Icon(e.icono, color: e.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(detalle.medicamento.nombre, style: Tema.subtitulo(tamano: 15.5)),
                  Text(
                    '${conFecha ? '${formatoFecha(t.fechaHoraProgramada)} · ' : ''}'
                    '${formatoHora12(t.fechaHoraProgramada.hour, t.fechaHoraProgramada.minute)} · '
                    '${detalle.medicamento.dosis.texto}'
                    '${confirmada == null ? '' : ' · registrada ${formatoHora12(confirmada.hour, confirmada.minute)}'}',
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
                  ),
                ],
              ),
            ),
            if (onRegistrar != null)
              FilledButton(onPressed: onRegistrar, child: const Text('Registrar'))
            else
              EstadoChip(estado: t.estado, proxima: proxima),
          ],
        ),
      ),
    );
  }
}

class _Tratamiento extends StatelessWidget {
  const _Tratamiento({required this.paciente});

  final Usuario paciente;

  String _horarios(Medicamento m) => m.horarios
      .map((h) => formatoHora12(h.hora, h.minuto))
      .join(', ');

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final meds = app.medicamentosDePaciente(paciente.id);
    final esProfesional = app.usuario?.rol == RolUsuario.profesional && app.profesionalHabilitado;
    final propuestas = esProfesional ? app.propuestasDe(paciente.id) : const <PropuestaCambio>[];
    if (meds.isEmpty) {
      return const EstadoVacio(icono: Icons.medication_outlined, titulo: 'Sin tratamientos registrados');
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final m in meds) Padding(padding: const EdgeInsets.only(bottom: 10), child: _tarjeta(context, m, esProfesional)),
        if (propuestas.isNotEmpty) ...[
          const SeccionTitulo('Propuestas de cambio', icono: Icons.rate_review_rounded),
          for (final p in propuestas) _propuesta(context, p),
        ],
      ],
    );
  }

  Widget _propuesta(BuildContext context, PropuestaCambio p) {
    final app = AppScope.of(context);
    final c = context.c;
    final m = app.medicamentosDePaciente(paciente.id).where((x) => x.id == p.medicamentoId).firstOrNull;
    final color = switch (p.estado) {
      EstadoPropuesta.pendiente => c.ambar,
      EstadoPropuesta.aceptada => c.verde,
      EstadoPropuesta.rechazada => c.rojo,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MediTarjeta(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${m?.nombre ?? 'Medicamento'} · ${p.tipo.etiqueta}', style: Tema.subtitulo(tamano: 15)),
              Text('${p.detalle} · ${fechaTexto(p.fecha)}', style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
            ]),
          ),
          Pastilla(texto: p.estado.etiqueta, color: color, fondo: color.withAlpha(30)),
        ]),
      ),
    );
  }

  Widget _tarjeta(BuildContext context, Medicamento m, bool esProfesional) {
        final app = AppScope.of(context);
        final c = context.c;
        final fin = m.fechaFin;
        final proximas = m.activo ? app.proximasTomas(m, cantidad: 3) : const <DateTime>[];
        return MediTarjeta(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: m.activo ? c.degradado : null,
                      color: m.activo ? null : c.campo,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(Icons.medication_rounded, color: m.activo ? Colors.white : c.textoSuave),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.nombre, style: Tema.subtitulo(tamano: 17)),
                        Text(m.dosis.texto, style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                      ],
                    ),
                  ),
                  Pastilla(
                    texto: m.activo ? 'Activo' : 'Inactivo',
                    color: m.activo ? c.verde : c.textoSuave,
                    fondo: m.activo ? c.verdeSuave : c.campo,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _dato(context, Icons.schedule_rounded, '${m.horario.descripcionFrecuencia} · ${_horarios(m)}'),
              _dato(context, Icons.play_circle_outline_rounded, 'Inicio: ${formatoFecha(m.fechaInicio)}'),
              _dato(context, Icons.flag_outlined,
                  fin == null ? 'Tratamiento continuo' : 'Fin: ${formatoFecha(fin)} (${m.descripcionDuracion})'),
              if (m.indicacionAlimento != null)
                _dato(context, Icons.restaurant_rounded, m.indicacionAlimento!.etiqueta),
              if ((m.informacionAdicional ?? '').trim().isNotEmpty)
                _dato(context, Icons.notes_rounded, m.informacionAdicional!.trim()),
              if (m.existencias != null)
                _dato(context, Icons.inventory_2_outlined, 'Existencias: ${m.existencias!.toStringAsFixed(0)} unidades'),
              if (proximas.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in proximas)
                      Pastilla(
                        texto: '${mismoDia(p, app.ahora) ? 'Hoy' : formatoFecha(p)} ${formatoHora12(p.hour, p.minute)}',
                        icono: Icons.upcoming_rounded,
                        color: c.azul,
                        fondo: c.azulSuave,
                      ),
                  ],
                ),
              ],
              if (esProfesional && m.activo) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context)
                        .pushNamed(rutaProponerCambio, arguments: (paciente.id, m.id)),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Proponer cambio'),
                  ),
                ),
              ],
            ],
          ),
        );
  }

  Widget _dato(BuildContext context, IconData icono, String texto) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icono, size: 17, color: context.c.textoSuave),
            const SizedBox(width: 8),
            Expanded(child: Text(texto, style: Tema.cuerpo(tamano: 14))),
          ],
        ),
      );
}

class _Historial extends StatefulWidget {
  const _Historial({required this.paciente});

  final Usuario paciente;

  @override
  State<_Historial> createState() => _HistorialState();
}

class _HistorialState extends State<_Historial> {
  EstadoToma? _filtro;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final todas = app
        .tomasDePaciente(widget.paciente.id)
        .where((d) => !d.toma.fechaHoraProgramada.isAfter(app.ahora))
        .toList();
    final lista = _filtro == null ? todas : todas.where((d) => d.toma.estado == _filtro).toList();
    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(label: const Text('Todas'), selected: _filtro == null, onSelected: (_) => setState(() => _filtro = null)),
            for (final e in EstadoToma.values)
              ChoiceChip(
                label: Text(e == EstadoToma.tomada ? 'Tomadas' : e == EstadoToma.omitida ? 'Omitidas' : 'Pendientes'),
                selected: _filtro == e,
                onSelected: (_) => setState(() => _filtro = e),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: lista.isEmpty
              ? const EstadoVacio(icono: Icons.history_rounded, titulo: 'Sin registros')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: lista.length,
                  itemBuilder: (_, i) => _FilaToma(detalle: lista[i], ahora: app.ahora, conFecha: true),
                ),
        ),
      ],
    );
  }
}

class _Observaciones extends StatefulWidget {
  const _Observaciones({required this.paciente});

  final Usuario paciente;

  @override
  State<_Observaciones> createState() => _ObservacionesState();
}

class _ObservacionesState extends State<_Observaciones> {
  final TextEditingController _texto = TextEditingController();
  String? _medicamentoId;
  String? _error;
  bool _guardando = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final app = AppScope.leer(context);
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await app.registrarObservacion(widget.paciente.id, _texto.text, medicamentoId: _medicamentoId);
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error;
      if (error == null) {
        _texto.clear();
        _medicamentoId = null;
      }
    });
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Observación registrada.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final obs = app.observacionesDe(widget.paciente.id);
    final puede = app.puedeObservar(widget.paciente.id);
    final meds = app.medicamentosDePaciente(widget.paciente.id);
    final solicitudes = app.solicitudesDe(widget.paciente.id);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (solicitudes.isNotEmpty) ...[
          const SeccionTitulo('Incidencias y solicitudes del paciente', icono: Icons.report_problem_rounded),
          for (final s in solicitudes.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MediTarjeta(
                color: c.ambarSuave,
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.report_problem_rounded, color: c.ambar),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s.tipo.etiqueta} · ${formatoFecha(s.fecha)}', style: Tema.subtitulo(tamano: 14.5)),
                          Text(s.mensaje, style: Tema.cuerpo(tamano: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
        ],
        if (puede)
          MediTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Nueva observación', style: Tema.subtitulo(tamano: 17)),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: _medicamentoId,
                  decoration: const InputDecoration(labelText: 'Sobre (opcional)'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Tratamiento en general')),
                    for (final m in meds) DropdownMenuItem<String?>(value: m.id, child: Text(m.nombre)),
                  ],
                  onChanged: (v) => setState(() => _medicamentoId = v),
                ),
                const SizedBox(height: 12),
                MediCampo(
                  etiqueta: 'Observación',
                  controller: _texto,
                  maxLineas: 4,
                  hint: 'Ej. Revisamos el registro de la semana...',
                ),
                if (_error != null) MensajeError(_error!),
                BotonPrimario(
                  texto: _guardando ? 'Guardando...' : 'Registrar observación',
                  icono: Icons.save_rounded,
                  onPressed: _guardando ? null : _guardar,
                ),
              ],
            ),
          ),
        if (puede) const SizedBox(height: 12),
        if (obs.isEmpty)
          const SizedBox(
            height: 200,
            child: EstadoVacio(icono: Icons.sticky_note_2_outlined, titulo: 'Sin observaciones'),
          ),
        for (final o in obs) ...[
          MediTarjeta(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.medical_services_rounded, size: 18, color: c.violeta),
                    const SizedBox(width: 6),
                    Expanded(child: Text(app.nombreDeUsuario(o.profesionalId), style: Tema.subtitulo(tamano: 15))),
                    Text(formatoFecha(o.fecha), style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
                  ],
                ),
                if (o.medicamentoId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Sobre: ${meds.where((m) => m.id == o.medicamentoId).map((m) => m.nombre).firstOrNull ?? 'medicamento'}',
                      style: Tema.cuerpo(color: c.violeta, tamano: 13),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(o.texto, style: Tema.cuerpo(tamano: 15)),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
