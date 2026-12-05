import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/fechas.dart';
import '../domain/entities/toma.dart';
import '../domain/value_objects/estados.dart';
import '../domain/value_objects/resumen_diario.dart';
import '../presentation/app_scope.dart';
import '../presentation/app_state.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/tarjeta_logros.dart';

const List<String> _letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

/// "Tomada a las 08:05 a.m. · Desde el aviso".
String _textoConfirmacion(Toma t) {
  final c = t.fechaHoraConfirmacion;
  if (c == null) return 'Tomada';
  final hora = formatoHora12(c.hour, c.minute);
  final origen = t.origenConfirmacion?.etiqueta;
  return origen == null ? 'Tomada a las $hora' : 'Tomada a las $hora · $origen';
}

/// "Historial": los últimos 7 días en una gráfica, la racha y las tomas del día elegido.
class HistorialScreen extends StatefulWidget {
  /// Crea [HistorialScreen] con los datos indicados.
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  late DateTime _dia;

  /// Cuántos días muestra la gráfica: 7 (semanal) o 30 (mensual).
  int _diasGrafica = 7;

  /// Filtro por medicamento (null = todos).
  String? _medicamentoId;

  /// RESUMEN_DIARIO de un día; con filtro de medicamento se calcula solo con sus tomas.
  ResumenDiario _resumenDe(AppState app, DateTime dia) {
    final id = _medicamentoId;
    if (id == null) return app.resumenDe(dia);
    final t = app.tomasDe(dia).where((d) => d.medicamento.id == id).toList();
    return ResumenDiario(
      fecha: soloFecha(dia),
      programadas: t.length,
      tomadas: t.where((d) => d.toma.estado == EstadoToma.tomada).length,
      omitidas: t.where((d) => d.toma.estado == EstadoToma.omitida).length,
    );
  }

  Future<void> _elegirDia() async {
    final hoy = soloFecha(AppScope.leer(context).ahora);
    final elegido = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: DateTime(2020),
      lastDate: hoy,
    );
    if (elegido != null && mounted) setState(() => _dia = soloFecha(elegido));
  }

  @override
  void initState() {
    super.initState();
    _dia = soloFecha(AppScope.leer(context).ahora);
  }

  Future<void> _copiarReporte() async {
    final texto = AppScope.leer(context).reporteSemanal;
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: texto));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Reporte copiado. Pégalo en un mensaje para tu médico o cuidador.'),
      ));
  }

  String _etiquetaDia(DateTime hoy) {
    if (mismoDia(_dia, hoy)) return 'Hoy';
    if (mismoDia(_dia, sumarDias(hoy, -1))) return 'Ayer';
    return formatoFecha(_dia);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hoy = soloFecha(app.ahora);
    final dias = [
      for (var i = _diasGrafica - 1; i >= 0; i--) _resumenDe(app, sumarDias(hoy, -i)),
    ];
    final tomas = [
      for (final d in app.tomasDe(_dia))
        if (_medicamentoId == null || d.medicamento.id == _medicamentoId) d,
    ];
    final resumen = _resumenDe(app, _dia);

    return MediPagina(
      titulo: 'Historial',
      subtitulo: 'Cómo van tus tomas',
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          MediTarjeta(
            color: context.c.verdeSuave,
            bordeColor: context.c.verde.withAlpha(120),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.local_fire_department,
                    color: context.c.verde, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.racha.dias == 1
                            ? 'Racha: 1 día seguido'
                            : 'Racha: ${app.racha.dias} días seguidos',
                        style: Tema.subtitulo(color: context.c.verde),
                      ),
                      if (app.racha.fechaUltimoDiaCumplido != null)
                        Text(
                          'Último día cumplido: ${formatoFecha(app.racha.fechaUltimoDiaCumplido!)}',
                          style: Tema.cuerpo(
                              color: context.c.textoSuave, tamano: 14),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MediTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_diasGrafica == 7 ? 'Últimos 7 días' : 'Últimos 30 días',
                    style: Tema.subtitulo()),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Semana'),
                      selected: _diasGrafica == 7,
                      onSelected: (_) => setState(() => _diasGrafica = 7),
                    ),
                    ChoiceChip(
                      label: const Text('Mes'),
                      selected: _diasGrafica == 30,
                      onSelected: (_) => setState(() => _diasGrafica = 30),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: _medicamentoId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Medicamento',
                    prefixIcon: Icon(Icons.medication_outlined),
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                const SizedBox(height: 14),
                _Grafica(
                  dias: dias,
                  seleccionado: _dia,
                  onElegir: (d) => setState(() => _dia = soloFecha(d)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TarjetaLogros(logros: app.logros),
          const SizedBox(height: 14),
          BotonSecundario(
            texto: 'Copiar reporte semanal',
            icono: Icons.content_copy,
            onPressed: _copiarReporte,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              IconButton(
                tooltip: 'Día anterior',
                onPressed: () => setState(() => _dia = sumarDias(_dia, -1)),
                icon: const Icon(Icons.chevron_left, size: 32),
              ),
              Expanded(
                child: Column(
                  children: [
                    InkWell(
                      onTap: _elegirDia,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_etiquetaDia(hoy), style: Tema.titulo(tamano: 24)),
                          const SizedBox(width: 6),
                          Icon(Icons.calendar_month_outlined,
                              color: context.c.primario),
                        ],
                      ),
                    ),
                    Text(
                      resumen.programadas == 0
                          ? 'Sin tomas'
                          : '${resumen.tomadas} de ${resumen.programadas} tomadas · ${resumen.porcentaje.round()}%'
                              '${resumen.omitidas > 0 ? ' · ${resumen.omitidas} omitidas' : ''}',
                      style: Tema.cuerpo(color: context.c.textoSuave),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Día siguiente',
                onPressed: mismoDia(_dia, hoy)
                    ? null
                    : () => setState(() => _dia = sumarDias(_dia, 1)),
                icon: const Icon(Icons.chevron_right, size: 32),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (tomas.isEmpty)
            const SizedBox(
              height: 220,
              child: EstadoVacio(
                icono: Icons.event_busy,
                titulo: 'No hay tomas este día',
                mensaje: 'Aquí aparecerán tus medicinas con su estado.',
              ),
            )
          else
            for (final d in tomas)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MediTarjeta(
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
                                Text(
                                  formatoHora12(
                                    d.toma.fechaHoraProgramada.hour,
                                    d.toma.fechaHoraProgramada.minute,
                                  ),
                                  style: Tema.subtitulo(
                                      color: context.c.primarioOscuro,
                                      tamano: 18),
                                ),
                                Text(d.medicamento.nombre,
                                    style: Tema.subtitulo(tamano: 20)),
                                Text(
                                  d.medicamento.dosis.texto,
                                  style:
                                      Tema.cuerpo(color: context.c.textoSuave),
                                ),
                                DetallesMedicina(
                                    medicamento: d.medicamento, tamano: 14),
                              ],
                            ),
                          ),
                          EstadoChip(estado: d.toma.estado),
                        ],
                      ),
                      if (d.toma.estado == EstadoToma.tomada)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle_outline,
                                  size: 20, color: context.c.verde),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(_textoConfirmacion(d.toma),
                                    style: Tema.cuerpo(
                                        color: context.c.verde, tamano: 15)),
                              ),
                            ],
                          ),
                        ),
                      if (app.vecesPospuesta(d.toma.id) > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              Icon(Icons.snooze,
                                  size: 20, color: context.c.ambar),
                              const SizedBox(width: 6),
                              Text(
                                app.vecesPospuesta(d.toma.id) == 1
                                    ? 'Pospuesta 1 vez'
                                    : 'Pospuesta ${app.vecesPospuesta(d.toma.id)} veces',
                                style: Tema.cuerpo(
                                    color: context.c.ambar, tamano: 15),
                              ),
                            ],
                          ),
                        ),
                      for (final r in app.recordatoriosDe(d.toma.id))
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Icon(Icons.notifications_none,
                                  size: 18, color: context.c.textoSuave),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${r.tipo.etiqueta} · '
                                  '${formatoHora12(r.fechaHoraProgramada.hour, r.fechaHoraProgramada.minute)}'
                                  ' · ${r.estado.etiqueta}',
                                  style: Tema.cuerpo(
                                      color: context.c.textoSuave, tamano: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      for (final aviso in app.avisosDeToma(d.toma.id))
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              Icon(Icons.notifications_active,
                                  size: 20, color: context.c.rojo),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(aviso,
                                    style: Tema.cuerpo(
                                        color: context.c.rojo, tamano: 15)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _Grafica extends StatelessWidget {
  const _Grafica(
      {required this.dias, required this.seleccionado, required this.onElegir});

  final List<ResumenDiario> dias;
  final DateTime seleccionado;
  final ValueChanged<DateTime> onElegir;

  Color _color(BuildContext context, ResumenDiario r) {
    if (r.programadas == 0) return context.c.borde;
    if (r.cumplido) return context.c.verde;
    if (r.tieneOmitidas) return context.c.rojo;
    return context.c.primario;
  }

  @override
  Widget build(BuildContext context) {
    final compacto = dias.length > 10;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final r in dias)
          Expanded(
            child: Semantics(
              button: true,
              label:
                  '${formatoFecha(r.fecha)}: ${r.tomadas} de ${r.programadas} tomadas',
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onElegir(r.fecha),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      Container(
                        height: 12 +
                            80 * (r.programadas == 0 ? 0 : r.porcentaje / 100),
                        width: compacto ? 6 : 26,
                        decoration: BoxDecoration(
                          color: _color(context, r),
                          borderRadius: BorderRadius.circular(8),
                          border: mismoDia(r.fecha, seleccionado)
                              ? Border.all(color: context.c.texto, width: 3)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                        compacto
                            ? (r.fecha.day % 5 == 0 ? '${r.fecha.day}' : ' ')
                            : _letras[r.fecha.weekday - 1],
                        style: TextStyle(
                          fontSize: compacto ? 11 : 16,
                          fontWeight: mismoDia(r.fecha, seleccionado)
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: context.c.texto,
                        ),
                      ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
