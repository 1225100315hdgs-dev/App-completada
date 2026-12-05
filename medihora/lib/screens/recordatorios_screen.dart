import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/value_objects/estados.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';

/// "Recordatorios": las tomas con recordatorio, su fecha y hora, tipo y estado.
/// Se pueden activar o desactivar. Los recordatorios los genera la app a partir
/// de las tomas (y de "Posponer"); aquí solo se gestionan.
class RecordatoriosScreen extends StatefulWidget {
  /// Crea [RecordatoriosScreen] con los datos indicados.
  const RecordatoriosScreen({super.key});

  @override
  State<RecordatoriosScreen> createState() => _RecordatoriosScreenState();
}

class _RecordatoriosScreenState extends State<RecordatoriosScreen> {
  bool _soloPendientes = true;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final todos = app.misRecordatorios;
    final lista = todos
        .where((x) => !_soloPendientes || x.toma.toma.estado == EstadoToma.pendiente)
        .toList();

    return MediPagina(
      titulo: 'Recordatorios',
      subtitulo: 'Activa o desactiva tus avisos',
      accionSuperior: const BotonVolver(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('De tomas pendientes'),
                selected: _soloPendientes,
                onSelected: (_) => setState(() => _soloPendientes = true),
              ),
              ChoiceChip(
                label: const Text('Todos'),
                selected: !_soloPendientes,
                onSelected: (_) => setState(() => _soloPendientes = false),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: lista.isEmpty
                ? const EstadoVacio(
                    icono: Icons.notifications_none,
                    titulo: 'No hay recordatorios',
                    mensaje: 'Se crean solos cuando agregas un medicamento.',
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      for (final x in lista.take(100))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: MediTarjeta(
                            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(x.toma.medicamento.nombre,
                                          style: Tema.subtitulo(tamano: 20)),
                                      Text(
                                        '${formatoFecha(x.recordatorio.fechaHoraProgramada)} · '
                                        '${formatoHora12(x.recordatorio.fechaHoraProgramada.hour, x.recordatorio.fechaHoraProgramada.minute)}',
                                        style: Tema.cuerpo(
                                            color: c.primarioOscuro, tamano: 15),
                                      ),
                                      Text(
                                        '${x.recordatorio.tipo.etiqueta} · ${x.recordatorio.estado.etiqueta}',
                                        style: Tema.cuerpo(
                                            color: c.textoSuave, tamano: 14),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: x.recordatorio.estado ==
                                      EstadoRecordatorio.programado,
                                  onChanged: _puedeCambiar(x.recordatorio.estado) &&
                                          x.toma.toma.estado == EstadoToma.pendiente
                                      ? (_) => app.alternarRecordatorio(
                                          x.recordatorio.id)
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  bool _puedeCambiar(EstadoRecordatorio e) =>
      e == EstadoRecordatorio.programado || e == EstadoRecordatorio.cancelado;
}
