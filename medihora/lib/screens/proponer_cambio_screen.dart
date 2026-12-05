import 'package:flutter/material.dart';

import '../domain/entities/propuesta_cambio.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// El profesional propone un cambio. Argumento: (pacienteId, medicamentoId).
class ProponerCambioScreen extends StatefulWidget {
  /// Crea [ProponerCambioScreen] con los datos indicados.
  const ProponerCambioScreen({super.key});

  @override
  State<ProponerCambioScreen> createState() => _ProponerCambioScreenState();
}

class _ProponerCambioScreenState extends State<ProponerCambioScreen> {
  TipoPropuesta _tipo = TipoPropuesta.horario;
  TimeOfDay _hora = const TimeOfDay(hour: 8, minute: 0);
  final _cantidad = TextEditingController();
  final _unidad = TextEditingController();
  final _motivo = TextEditingController();
  String? _error;
  bool _enviando = false;

  @override
  void dispose() {
    _cantidad.dispose();
    _unidad.dispose();
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final arg = ModalRoute.of(context)?.settings.arguments;
    final (pacienteId, medicamentoId) = arg is (String, String) ? arg : ('', '');
    final med = app.medicamentosDePaciente(pacienteId).where((m) => m.id == medicamentoId).firstOrNull;
    final paciente = app.pacientePorId(pacienteId);
    if (_unidad.text.isEmpty && med != null) _unidad.text = med.dosis.unidad;

    Future<void> enviar() async {
      setState(() => _enviando = true);
      final error = await app.proponerCambio(
        pacienteId: pacienteId,
        medicamentoId: medicamentoId,
        tipo: _tipo,
        motivo: _motivo.text,
        hora: _hora.hour,
        minuto: _hora.minute,
        cantidad: double.tryParse(_cantidad.text.replaceAll(',', '.')),
        unidad: _unidad.text,
      );
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _error = error;
      });
      if (error == null) {
        avisar(this.context, 'Propuesta enviada. ${paciente?.nombre ?? 'El paciente'} decidirá si la acepta.');
        Navigator.pop(this.context);
      }
    }

    return MediPagina(
      ancho: 640,
      titulo: 'Proponer un cambio',
      subtitulo: med == null ? null : '${med.nombre} · ${paciente?.nombre ?? ''}',
      accionSuperior: const BotonVolver(),
      child: med == null
          ? const Center(child: Text('No encontramos el medicamento.'))
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                MediTarjeta(
                  color: c.azulSuave,
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Actual: ${med.dosis.texto}, ${med.horario.formato12} (${med.horario.descripcionFrecuencia.toLowerCase()}). '
                    'El tratamiento no cambia hasta que el paciente acepte tu propuesta.',
                    style: Tema.cuerpo(tamano: 14),
                  ),
                ),
                const SizedBox(height: 14),
                SegmentedButton<TipoPropuesta>(
                  segments: [
                    for (final t in TipoPropuesta.values) ButtonSegment(value: t, label: Text(t.etiqueta)),
                  ],
                  selected: {_tipo},
                  onSelectionChanged: (s) => setState(() => _tipo = s.first),
                ),
                const SizedBox(height: 14),
                if (_tipo == TipoPropuesta.horario)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.schedule_rounded, color: c.primario),
                    title: Text('Nuevo horario: ${_hora.format(context)}', style: Tema.subtitulo(tamano: 16)),
                    subtitle: const Text('Toca para elegir'),
                    onTap: () async {
                      final t = await showTimePicker(context: context, initialTime: _hora);
                      if (t != null) setState(() => _hora = t);
                    },
                  ),
                if (_tipo == TipoPropuesta.dosis)
                  Row(children: [
                    Expanded(
                      child: MediCampo(
                        etiqueta: 'Cantidad',
                        controller: _cantidad,
                        teclado: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: MediCampo(etiqueta: 'Unidad', controller: _unidad)),
                  ]),
                if (_tipo == TipoPropuesta.suspender)
                  Pastilla(
                    texto: 'El paciente dejará de recibir recordatorios de este medicamento si acepta.',
                    icono: Icons.info_outline,
                    color: c.ambar,
                    fondo: c.ambarSuave,
                  ),
                const SizedBox(height: 14),
                MediCampo(etiqueta: 'Motivo (lo verá el paciente)', controller: _motivo, maxLineas: 4),
                if (_error != null) ...[const SizedBox(height: 10), MensajeError(_error!)],
                const SizedBox(height: 16),
                BotonPrimario(
                  texto: _enviando ? 'Enviando…' : 'Enviar propuesta',
                  icono: Icons.send_rounded,
                  onPressed: _enviando ? null : enviar,
                ),
              ],
            ),
    );
  }
}
