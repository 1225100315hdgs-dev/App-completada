import 'package:flutter/material.dart';

import '../domain/entities/medicamento.dart';

import '../core/fechas.dart';
import '../domain/entities/toma_detalle.dart';
import '../domain/services/seguimiento_service.dart';
import '../domain/value_objects/estados.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/medi_pagina.dart';

String _fechaHora(DateTime d) =>
    '${formatoFecha(d)} · ${formatoHora12(d.hour, d.minute)}';

/// "Agenda de tomas": medicamento, fecha y hora programada, estado y confirmación.
/// Se filtra por fecha, medicamento y estado. Las tomas las genera la app a partir
/// del horario del medicamento: aquí no se crean a mano.
class TomasScreen extends StatefulWidget {
  /// Crea [TomasScreen] con los datos indicados.
  const TomasScreen({super.key});

  @override
  State<TomasScreen> createState() => _TomasScreenState();
}

class _TomasScreenState extends State<TomasScreen> {
  DateTime? _fecha;
  String? _medicamentoId;
  EstadoToma? _estado;

  Future<void> _elegirFecha() async {
    final app = AppScope.leer(context);
    final hoy = soloFecha(app.ahora);
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha ?? hoy,
      firstDate: DateTime(2020),
      lastDate: sumarDias(hoy, 365),
    );
    if (elegida != null && mounted) setState(() => _fecha = soloFecha(elegida));
  }

  Future<void> _tomar(TomaDetalle d) async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    final ok = await app.confirmarToma(d.toma.id, OrigenConfirmacion.lista);
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(ok ? 'Toma registrada.' : 'Esta toma ya no está pendiente.')));
  }

  Future<void> _omitir(TomaDetalle d) async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    final seguro = await confirmar(
      context,
      titulo: '¿Omitir esta toma?',
      mensaje: 'Quedará como omitida y, si lo configuraste, se avisará a tus cuidadores.',
      boton: 'Omitir',
      peligro: true,
    );
    if (!seguro) return;
    final ok = await app.omitirToma(d.toma.id);
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(ok ? 'Toma omitida.' : 'Esta toma ya no está pendiente.')));
  }

  Future<void> _corregir(TomaDetalle d) async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    final seguro = await confirmar(
      context,
      titulo: '¿Corregir a «Tomada»?',
      mensaje: 'La toma pasará de «Omitida» a «Tomada». Se conserva el registro '
          'anterior y la hora de la corrección. Solo se puede corregir una vez.',
      boton: 'Corregir',
    );
    if (!seguro) return;
    final error = await app.corregirToma(d.toma.id);
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Toma corregida.')));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final todas = app.todasMisTomas;

    final proximas = _fecha == null && _estado != EstadoToma.tomada && _estado != EstadoToma.omitida
        ? app.proximasProgramadas.where((p) => _medicamentoId == null || p.medicamento.id == _medicamentoId).toList()
        : const <({Medicamento medicamento, DateTime cuando})>[];
    final lista = todas.where((d) {
      if (_fecha != null && !mismoDia(d.toma.fechaHoraProgramada, _fecha!)) return false;
      if (_medicamentoId != null && d.medicamento.id != _medicamentoId) return false;
      if (_estado != null && d.toma.estado != _estado) return false;
      return true;
    }).toList();

    return MediPagina(
      titulo: 'Agenda de tomas',
      subtitulo: 'Se generan con el horario de cada medicamento',
      accionSuperior: const BotonVolver(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _elegirFecha,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(_fecha == null ? 'Todas las fechas' : formatoFecha(_fecha!)),
                ),
              ),
              if (_fecha != null)
                IconButton(
                  tooltip: 'Quitar fecha',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _fecha = null),
                ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            initialValue: _medicamentoId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Medicamento',
              prefixIcon: Icon(Icons.medication_outlined),
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: [
              const DropdownMenuItem<String?>(
                  value: null, child: Text('Todos los medicamentos')),
              for (final m in app.medicamentos)
                DropdownMenuItem<String?>(
                  value: m.id,
                  child: Text(m.activo ? m.nombre : '${m.nombre} (inactivo)'),
                ),
            ],
            onChanged: (v) => setState(() => _medicamentoId = v),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Todas'),
                selected: _estado == null,
                onSelected: (_) => setState(() => _estado = null),
              ),
              for (final e in EstadoToma.values)
                ChoiceChip(
                  label: Text(switch (e) {
                    EstadoToma.pendiente => 'Pendientes',
                    EstadoToma.tomada => 'Tomadas',
                    EstadoToma.omitida => 'Omitidas',
                  }),
                  selected: _estado == e,
                  onSelected: (_) => setState(() => _estado = e),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: lista.isEmpty && proximas.isEmpty
                ? const EstadoVacio(
                    icono: Icons.event_busy,
                    titulo: 'No hay tomas con ese filtro',
                    mensaje: 'Las tomas aparecen cuando agregas un medicamento.',
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      if (proximas.isNotEmpty) ...[
                        Text('Próximas', style: Tema.subtitulo(tamano: 16)),
                        const SizedBox(height: 8),
                        for (final p in proximas)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: MediTarjeta(
                              color: c.azulSuave,
                              padding: const EdgeInsets.all(14),
                              child: Row(children: [
                                Icon(Icons.upcoming_rounded, color: c.azul),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(p.medicamento.nombre, style: Tema.subtitulo(tamano: 16)),
                                    Text('${p.medicamento.dosis.texto} · ${_fechaHora(p.cuando)}',
                                        style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                                  ]),
                                ),
                                Text('Programada', style: Tema.etiqueta(color: c.azul)),
                              ]),
                            ),
                          ),
                        if (lista.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('Registro', style: Tema.subtitulo(tamano: 16)),
                          const SizedBox(height: 8),
                        ],
                      ],
                      for (final d in lista.take(150))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _TarjetaToma(
                            detalle: d,
                            puedeCorregir: d.toma.estado == EstadoToma.omitida &&
                                !d.toma.corregida &&
                                app.ahora.difference(d.toma.fechaHoraProgramada) <=
                                    SeguimientoService.ventanaCorreccion,
                            onTomar: () => _tomar(d),
                            onOmitir: () => _omitir(d),
                            onCorregir: () => _corregir(d),
                          ),
                        ),
                      if (lista.length > 150)
                        Text('Se muestran las 150 más recientes. Usa los filtros para afinar.',
                            style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaToma extends StatelessWidget {
  const _TarjetaToma({
    required this.detalle,
    required this.puedeCorregir,
    required this.onTomar,
    required this.onOmitir,
    required this.onCorregir,
  });

  final TomaDetalle detalle;
  final bool puedeCorregir;
  final VoidCallback onTomar;
  final VoidCallback onOmitir;
  final VoidCallback onCorregir;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = detalle.toma;
    final m = detalle.medicamento;
    return MediTarjeta(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.nombre, style: Tema.subtitulo(tamano: 20)),
                    Text(m.dosis.texto,
                        style: Tema.cuerpo(color: c.textoSuave, tamano: 15)),
                    const SizedBox(height: 2),
                    Text('Programada: ${_fechaHora(t.fechaHoraProgramada)}',
                        style: Tema.cuerpo(color: c.primarioOscuro, tamano: 15)),
                  ],
                ),
              ),
              EstadoChip(estado: t.estado),
            ],
          ),
          if (t.fechaHoraConfirmacion != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${t.estado == EstadoToma.omitida ? 'Omitida' : 'Confirmada'}: '
                '${_fechaHora(t.fechaHoraConfirmacion!)}'
                '${t.origenConfirmacion == null ? '' : ' · ${t.origenConfirmacion!.etiqueta}'}',
                style: Tema.cuerpo(color: c.textoSuave, tamano: 14),
              ),
            ),
          if (t.corregida)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Corregida el ${_fechaHora(t.fechaHoraCorreccion ?? t.fechaHoraProgramada)}. '
                'Antes: ${t.estadoAnterior == EstadoToma.omitida ? 'Omitida' : t.estadoAnterior == EstadoToma.tomada ? 'Tomada' : 'Pendiente'}.',
                style: Tema.cuerpo(color: c.ambar, tamano: 14),
              ),
            ),
          if (t.estado == EstadoToma.pendiente) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: BotonExito(texto: 'Ya lo tomé', onPressed: onTomar)),
                const SizedBox(width: 10),
                Expanded(
                  child: BotonSecundario(
                    texto: 'Omitir',
                    icono: Icons.close,
                    peligro: true,
                    onPressed: onOmitir,
                  ),
                ),
              ],
            ),
          ],
          if (puedeCorregir) ...[
            const SizedBox(height: 10),
            BotonSecundario(
              texto: 'Corregir: sí la tomé',
              icono: Icons.history,
              onPressed: onCorregir,
            ),
          ],
        ],
      ),
    );
  }
}
