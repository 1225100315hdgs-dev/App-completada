import 'package:flutter/material.dart';

import '../domain/entities/cita_medica.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Citas médicas del paciente con recordatorio el día anterior y 2 horas antes.
class CitasScreen extends StatelessWidget {
  /// Crea [CitasScreen] con los datos indicados.
  const CitasScreen({super.key});

  Future<void> _editar(BuildContext context, [CitaMedica? cita]) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormularioCita(cita: cita),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final ahora = app.ahora;
    final proximas = app.proximasCitas;
    final pasadas = app.misCitas.where((x) => !x.esFutura(ahora)).toList().reversed.toList();

    Widget tarjeta(CitaMedica x, {bool pasada = false}) {
      final faltan = x.fecha.difference(ahora);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: MediTarjeta(
          onTap: pasada ? null : () => _editar(context, x),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: pasada ? c.campo : c.azulSuave,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(children: [
                  Text('${x.fecha.day}', style: Tema.subtitulo(tamano: 20).copyWith(color: pasada ? c.textoSuave : c.azul)),
                  Text(fechaTexto(x.fecha).split(' ').last, style: Tema.etiqueta(color: pasada ? c.textoSuave : c.azul)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(x.motivo, style: Tema.subtitulo(tamano: 16)),
                    Text(
                      [horaTexto(x.fecha), if (x.profesional != null) x.profesional!, if (x.lugar != null) x.lugar!]
                          .join(' · '),
                      style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5),
                    ),
                    if (x.notas != null) ...[
                      const SizedBox(height: 4),
                      Text(x.notas!, style: Tema.cuerpo(tamano: 13.5)),
                    ],
                    if (!pasada && faltan.inHours < 48) ...[
                      const SizedBox(height: 6),
                      Pastilla(
                        texto: faltan.inHours < 24 ? 'Es pronto' : 'Mañana',
                        color: c.ambar,
                        fondo: c.ambarSuave,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Eliminar',
                icon: Icon(Icons.delete_outline_rounded, color: c.textoSuave),
                onPressed: () async {
                  final ok = await confirmar(context,
                      titulo: '¿Eliminar esta cita?', mensaje: x.motivo, boton: 'Eliminar', peligro: true);
                  if (ok) await app.eliminarCita(x.id);
                },
              ),
            ],
          ),
        ),
      );
    }

    return MediPagina(
      ancho: 760,
      titulo: 'Mis citas médicas',
      subtitulo: 'Te recordamos un día antes y 2 horas antes',
      accionSuperior: const BotonVolver(),
      fab: MediFab(texto: 'Agregar cita', onPressed: () => _editar(context)),
      child: (proximas.isEmpty && pasadas.isEmpty)
          ? const EstadoVacio(
              icono: Icons.event_available_outlined,
              titulo: 'No tienes citas registradas',
              mensaje: 'Toca «Agregar cita» para que no se te olvide ninguna.',
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                if (proximas.isNotEmpty) ...[
                  const SeccionTitulo('Próximas', icono: Icons.upcoming_rounded),
                  for (final x in proximas) tarjeta(x),
                ],
                if (pasadas.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const SeccionTitulo('Anteriores', icono: Icons.history_rounded),
                  for (final x in pasadas.take(10)) tarjeta(x, pasada: true),
                ],
              ],
            ),
    );
  }
}

class _FormularioCita extends StatefulWidget {
  const _FormularioCita({this.cita});

  final CitaMedica? cita;

  @override
  State<_FormularioCita> createState() => _FormularioCitaState();
}

class _FormularioCitaState extends State<_FormularioCita> {
  late final _motivo = TextEditingController(text: widget.cita?.motivo);
  late final _profesional = TextEditingController(text: widget.cita?.profesional);
  late final _lugar = TextEditingController(text: widget.cita?.lugar);
  late final _notas = TextEditingController(text: widget.cita?.notas);
  late DateTime _fecha = widget.cita?.fecha ?? DateTime.now().add(const Duration(days: 1));
  String? _error;
  bool _guardando = false;

  @override
  void dispose() {
    for (final c in [_motivo, _profesional, _lugar, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_fecha));
    if (t == null) return;
    setState(() => _fecha = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _guardar() async {
    final app = AppScope.leer(context);
    setState(() => _guardando = true);
    final error = await app.guardarCita(
      id: widget.cita?.id,
      fecha: _fecha,
      motivo: _motivo.text,
      profesional: _profesional.text,
      lugar: _lugar.text,
      notas: _notas.text,
    );
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error;
    });
    if (error == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.cita == null ? 'Nueva cita' : 'Editar cita', style: Tema.subtitulo(tamano: 19)),
            const SizedBox(height: 12),
            MediCampo(etiqueta: 'Motivo', controller: _motivo, hint: 'Control de presión', icono: Icons.edit_note_rounded),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.event_rounded, color: c.primario),
              title: Text(fechaHoraTexto(_fecha), style: Tema.cuerpo(tamano: 16).copyWith(fontWeight: FontWeight.w600)),
              subtitle: const Text('Toca para cambiar la fecha y la hora'),
              onTap: _elegirFecha,
            ),
            MediCampo(etiqueta: 'Médico o especialidad (opcional)', controller: _profesional, icono: Icons.person_outline),
            const SizedBox(height: 10),
            MediCampo(etiqueta: 'Lugar (opcional)', controller: _lugar, icono: Icons.place_outlined),
            const SizedBox(height: 10),
            MediCampo(etiqueta: 'Notas (opcional)', controller: _notas, maxLineas: 3, icono: Icons.notes_rounded),
            if (_error != null) ...[const SizedBox(height: 10), MensajeError(_error!)],
            const SizedBox(height: 14),
            BotonPrimario(
              texto: _guardando ? 'Guardando…' : 'Guardar cita',
              icono: Icons.check_rounded,
              onPressed: _guardando ? null : _guardar,
            ),
          ],
        ),
      ),
    );
  }
}
