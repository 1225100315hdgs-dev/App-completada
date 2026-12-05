import 'package:flutter/material.dart';

import '../domain/value_objects/preferencias_notificacion.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Lista para la farmacia: qué medicamentos se están acabando y cuánto queda.
class FarmaciaScreen extends StatelessWidget {
  /// Crea [FarmaciaScreen] con los datos indicados.
  const FarmaciaScreen({super.key});

  Future<void> _surtir(BuildContext context, String id, String nombre, String unidad) async {
    final app = AppScope.leer(context);
    final ctrl = TextEditingController();
    final cantidad = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Surtí $nombre'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: '¿Cuántas $unidad compraste?'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text.replaceAll(',', '.'))),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (cantidad == null || !context.mounted) return;
    final error = await app.reabastecerMedicamento(id, cantidad);
    if (context.mounted) avisar(context, error ?? 'Listo, actualizamos tus existencias.');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final lista = app.listaFarmacia;
    final faltan = app.porAcabarse;
    final dias = app.preferencias.diasAvisoExistencias;

    return MediPagina(
      ancho: 760,
      titulo: 'Lista para la farmacia',
      subtitulo: 'Te avisamos cuando te queden $dias días o menos',
      accionSuperior: const BotonVolver(),
      child: lista.isEmpty
          ? const EstadoVacio(
              icono: Icons.medication_outlined,
              titulo: 'No tienes medicamentos activos',
              mensaje: 'Cuando agregues uno y escribas cuántas tienes, verás aquí cuándo se acaban.',
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                if (faltan.isNotEmpty)
                  MediTarjeta(
                    color: c.ambarSuave,
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Icon(Icons.shopping_bag_outlined, color: c.ambar),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          faltan.length == 1
                              ? 'Un medicamento se está acabando.'
                              : '${faltan.length} medicamentos se están acabando.',
                          style: Tema.cuerpo(tamano: 15).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ]),
                  ),
                const SizedBox(height: 12),
                for (final x in lista)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MediTarjeta(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(x.medicamento.nombre, style: Tema.subtitulo(tamano: 16)),
                                Text(x.medicamento.dosis.texto, style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5)),
                                const SizedBox(height: 6),
                                if (x.medicamento.existencias == null)
                                  Pastilla(texto: 'Sin control de existencias', color: c.textoSuave, fondo: c.campo)
                                else
                                  Pastilla(
                                    texto: x.dias == null
                                        ? 'Quedan ${_n(x.medicamento.existencias!)}'
                                        : x.dias! < 1
                                            ? 'Ya casi no queda'
                                            : 'Para unos ${x.dias!.floor()} días',
                                    color: (x.dias ?? 99) <= dias ? c.ambar : c.verde,
                                    fondo: (x.dias ?? 99) <= dias ? c.ambarSuave : c.verdeSuave,
                                  ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _surtir(context, x.medicamento.id, x.medicamento.nombre, x.medicamento.dosis.unidad),
                            icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                            label: const Text('Ya surtí'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                BotonPrimario(
                  texto: 'Compartir lista',
                  icono: Icons.ios_share_rounded,
                  onPressed: () => Plataforma.compartirTexto(app.textoListaFarmacia, asunto: 'Lista para la farmacia'),
                ),
                const SizedBox(height: 14),
                TarjetaConTitulo(
                  titulo: '¿Con cuántos días de anticipación te avisamos?',
                  icono: Icons.notifications_active_outlined,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final d in PreferenciasNotificacion.opcionesDiasExistencias)
                          ChoiceChip(
                            label: Text('$d días'),
                            selected: dias == d,
                            onSelected: (_) => app.guardarPreferencias(app.preferencias.copiarCon(diasAvisoExistencias: d)),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  static String _n(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
}
