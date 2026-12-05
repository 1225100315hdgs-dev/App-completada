import 'package:flutter/material.dart';

import '../domain/entities/propuesta_cambio.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// El paciente revisa los cambios que propone su profesional y decide.
class PropuestasScreen extends StatelessWidget {
  /// Crea [PropuestasScreen] con los datos indicados.
  const PropuestasScreen({super.key});

  Future<void> _responder(BuildContext context, PropuestaCambio p, bool acepta) async {
    final app = AppScope.leer(context);
    final m = app.medicamentoPorId(p.medicamentoId);
    final ok = await confirmar(
      context,
      titulo: acepta ? '¿Aceptar el cambio?' : '¿Rechazar el cambio?',
      mensaje: acepta
          ? 'Se actualizará ${m?.nombre ?? 'el medicamento'}: ${p.detalle.toLowerCase()}. '
              'Tus próximas tomas se programarán con el cambio.'
          : 'Tu tratamiento queda igual. Le avisaremos a tu profesional.',
      boton: acepta ? 'Aceptar' : 'Rechazar',
      peligro: !acepta,
    );
    if (!ok || !context.mounted) return;
    final error = await app.responderPropuesta(p.id, acepta: acepta);
    if (context.mounted) avisar(context, error ?? (acepta ? 'Cambio aplicado.' : 'Propuesta rechazada.'));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final todas = app.misPropuestas;

    return MediPagina(
      ancho: 760,
      titulo: 'Cambios propuestos',
      subtitulo: 'Nada cambia hasta que tú lo aceptes',
      accionSuperior: const BotonVolver(),
      child: todas.isEmpty
          ? const EstadoVacio(
              icono: Icons.rule_rounded,
              titulo: 'No hay propuestas',
              mensaje: 'Cuando tu profesional de salud proponga un ajuste, aparecerá aquí.',
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                for (final p in todas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MediTarjeta(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                              child: Text(
                                app.medicamentoPorId(p.medicamentoId)?.nombre ?? 'Medicamento',
                                style: Tema.subtitulo(tamano: 17),
                              ),
                            ),
                            Pastilla(
                              texto: p.estado.etiqueta,
                              color: switch (p.estado) {
                                EstadoPropuesta.pendiente => c.ambar,
                                EstadoPropuesta.aceptada => c.verde,
                                EstadoPropuesta.rechazada => c.textoSuave,
                              },
                              fondo: switch (p.estado) {
                                EstadoPropuesta.pendiente => c.ambarSuave,
                                EstadoPropuesta.aceptada => c.verdeSuave,
                                EstadoPropuesta.rechazada => c.campo,
                              },
                            ),
                          ]),
                          const SizedBox(height: 6),
                          Text('${p.tipo.etiqueta} · ${p.detalle}', style: Tema.cuerpo(tamano: 15).copyWith(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('Motivo: ${p.motivo}', style: Tema.cuerpo(tamano: 14)),
                          const SizedBox(height: 4),
                          Text(
                            'Propuesto por ${app.nombreDeUsuario(p.profesionalId)} · ${fechaTexto(p.fecha)}',
                            style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5),
                          ),
                          if (p.pendiente) ...[
                            const SizedBox(height: 12),
                            Row(children: [
                              Expanded(
                                child: BotonSecundario(
                                  texto: 'Rechazar',
                                  icono: Icons.close_rounded,
                                  onPressed: () => _responder(context, p, false),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: BotonPrimario(
                                  texto: 'Aceptar',
                                  icono: Icons.check_rounded,
                                  onPressed: () => _responder(context, p, true),
                                ),
                              ),
                            ]),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
