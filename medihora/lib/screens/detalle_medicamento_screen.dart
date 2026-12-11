import 'package:flutter/material.dart';

import '../domain/value_objects/estados.dart';

import '../core/fechas.dart';
import '../domain/entities/toma_detalle.dart';
import '../presentation/app_scope.dart';
import '../presentation/app_state.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/medi_pagina.dart';
import 'rutas.dart';
import '../presentation/widgets/foto_pastilla.dart';

String _fechaHora(DateTime d) =>
    '${formatoFecha(d)} · ${formatoHora12(d.hour, d.minute)}';

/// "Detalle de medicamento": sus datos, las próximas tomas y el historial relacionado
/// (solo lectura). Recibe como argumento el id del medicamento.
class DetalleMedicamentoScreen extends StatelessWidget {
  /// Crea [DetalleMedicamentoScreen] con los datos indicados.
  const DetalleMedicamentoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final id = ModalRoute.of(context)?.settings.arguments;
    final m = id is String ? app.medicamentoPorId(id) : null;

    if (m == null) {
      return const MediPagina(
        titulo: 'Medicamento',
        accionSuperior: BotonVolver(),
        child: EstadoVacio(
          icono: Icons.medication_outlined,
          titulo: 'No encontramos este medicamento',
        ),
      );
    }

    final proximas = app.proximasTomas(m, cantidad: 3);
    final historial = app.tomasDeMedicamento(m.id);
    final pasadas = <TomaDetalle>[
      for (final d in historial)
        if (!d.toma.fechaHoraProgramada.isAfter(app.ahora)) d,
    ];

    return MediPagina(
      titulo: m.nombre,
      subtitulo: m.activo ? 'Medicamento activo' : 'Medicamento inactivo',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          MediTarjeta(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              FotoPastilla(medicamentoId: m.id, tamano: 84, editable: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Foto de la pastilla', style: Tema.subtitulo(tamano: 16)),
                  Text('Tómale foto a la pastilla o a la caja para reconocerla fácil. Se guarda solo en tu teléfono.',
                      style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          MediTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Datos', style: Tema.subtitulo()),
                const SizedBox(height: 10),
                _Dato(icono: Icons.colorize_outlined, titulo: 'Dosis', valor: m.dosis.texto),
                _Dato(
                    icono: Icons.access_time,
                    titulo: 'Primera hora del día',
                    valor: m.horario.formato12),
                if (m.horariosAdicionales.isNotEmpty)
                  _Dato(
                      icono: Icons.more_time,
                      titulo: 'Horas adicionales',
                      valor: m.horariosAdicionales.map((h) => h.formato12).join(', ')),
                _Dato(
                    icono: Icons.repeat,
                    titulo: 'Frecuencia',
                    valor: m.horario.descripcionFrecuencia),
                _Dato(
                    icono: Icons.calendar_month_outlined,
                    titulo: 'Duración',
                    valor: m.descripcionDuracion),
                _Dato(
                    icono: Icons.event_available_outlined,
                    titulo: 'Inicio del tratamiento',
                    valor: formatoFecha(m.fechaInicio)),
                _Dato(
                    icono: Icons.event_busy_outlined,
                    titulo: 'Fin del tratamiento',
                    valor: m.fechaFin == null
                        ? 'Sin fecha de fin (continuo)'
                        : formatoFecha(sumarDias(m.fechaFin!, -1))),
                if (m.existencias != null)
                  _Dato(
                      icono: Icons.inventory_2_outlined,
                      titulo: 'Existencias',
                      valor: '${m.existencias!.toStringAsFixed(m.existencias! == m.existencias!.roundToDouble() ? 0 : 1)} ${m.dosis.unidad}'
                          '${m.diasDeExistencias == null ? '' : ' · alcanzan para unos ${m.diasDeExistencias!.floor()} días'}'),
                if (m.indicacionAlimento != null)
                  _Dato(
                      icono: Icons.restaurant_outlined,
                      titulo: 'Alimentos',
                      valor: m.indicacionAlimento!.etiqueta),
                if ((m.informacionAdicional ?? '').trim().isNotEmpty)
                  _Dato(
                      icono: Icons.notes,
                      titulo: 'Información adicional',
                      valor: m.informacionAdicional!.trim()),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MediTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Próximas tomas', style: Tema.subtitulo()),
                const SizedBox(height: 8),
                if (proximas.isEmpty)
                  Text(
                    m.activo
                        ? 'El tratamiento ya terminó.'
                        : 'Está inactivo: no se programan tomas.',
                    style: Tema.cuerpo(color: c.textoSuave),
                  )
                else
                  for (final t in proximas)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Icon(Icons.schedule, size: 20, color: c.primario),
                          const SizedBox(width: 8),
                          Text(_fechaHora(t), style: Tema.cuerpo()),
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
                Text('Historial de este medicamento', style: Tema.subtitulo()),
                const SizedBox(height: 8),
                if (pasadas.isEmpty)
                  Text('Todavía no hay tomas registradas.',
                      style: Tema.cuerpo(color: c.textoSuave))
                else
                  for (final d in pasadas.take(30))
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(_fechaHora(d.toma.fechaHoraProgramada),
                                style: Tema.cuerpo(tamano: 15)),
                          ),
                          EstadoChip(estado: d.toma.estado),
                        ],
                      ),
                    ),
                if (pasadas.length > 30)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Se muestran las 30 más recientes.',
                        style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BotonSecundario(
            texto: 'Registrar recarga',
            icono: Icons.add_box_outlined,
            onPressed: () => pedirTexto(context, app, m.id),
          ),
          const SizedBox(height: 10),
          BotonSecundario(
            texto: 'Editar medicamento',
            icono: Icons.edit_outlined,
            onPressed: () => Navigator.of(context)
                .pushNamed(rutaNuevaMedicina, arguments: m.id),
          ),
          const SizedBox(height: 10),
          if (m.activo)
            BotonSecundario(
              texto: 'Desactivar medicamento',
              icono: Icons.pause_circle_outline,
              peligro: true,
              onPressed: () async {
                final nav = Navigator.of(context);
                final ok = await confirmar(
                  context,
                  titulo: '¿Desactivar ${m.nombre}?',
                  mensaje:
                      'Dejará de generar tomas y avisos. Tu historial se conserva.',
                  boton: 'Desactivar',
                  peligro: true,
                );
                if (!ok) return;
                await app.desactivarMedicamento(m.id);
                nav.maybePop();
              },
            )
          else
            BotonSecundario(
              texto: 'Reactivar medicamento',
              icono: Icons.play_circle_outline,
              onPressed: () => app.reactivarMedicamento(m.id),
            ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.titulo, required this.valor});

  final IconData icono;
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 22, color: c.primario),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                Text(valor, style: Tema.cuerpo(tamano: 17)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pide cuántas unidades se compraron y las suma a las existencias.
Future<void> pedirTexto(BuildContext context, AppState app, String id) async {
  final controlador = TextEditingController();
  final mensajes = ScaffoldMessenger.of(context);
  final cantidad = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.c.tarjeta,
      title: Text('Registrar recarga', style: Tema.subtitulo()),
      content: TextField(
        controller: controlador,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Unidades que compraste',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
        FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controlador.text),
            child: const Text('Guardar')),
      ],
    ),
  );
  controlador.dispose();
  if (cantidad == null) return;
  final n = double.tryParse(cantidad.trim().replaceAll(',', '.'));
  final error = n == null ? 'Escribe una cantidad válida.' : await app.reabastecerMedicamento(id, n);
  mensajes
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(error ?? 'Recarga registrada.')));
}
