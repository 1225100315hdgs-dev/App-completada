import 'package:flutter/material.dart';

import '../domain/services/consulta_toma.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/foto_pastilla.dart';
import '../presentation/widgets/medi_pagina.dart';
import 'rutas.dart';

/// Pantalla «¿Ya me lo tomé?» (nueva en la versión 2.7).
///
/// Responde en letra grande, por cada medicamento activo, si la toma de hoy
/// ya se confirmó, quedó sin confirmar o todavía no toca, y cuál es la siguiente.
class YaTomeScreen extends StatelessWidget {
  /// Crea [YaTomeScreen] con los datos indicados.
  const YaTomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final respuestas = ConsultaToma.responderTodos(
      app.medicamentos,
      [for (final d in app.todasMisTomas) d.toma],
      app.ahora,
    );
    final pendientes = respuestas.where((r) => r.estado == EstadoConsultaToma.sinConfirmar).length;

    (IconData, Color, Color) estilo(EstadoConsultaToma e) => switch (e) {
          EstadoConsultaToma.yaTomada => (Icons.check_circle_rounded, c.verde, c.verdeSuave),
          EstadoConsultaToma.sinConfirmar => (Icons.help_rounded, c.rojo, c.rojoSuave),
          EstadoConsultaToma.omitida => (Icons.remove_circle_rounded, c.ambar, c.ambarSuave),
          EstadoConsultaToma.todaviaNo => (Icons.schedule_rounded, c.azul, c.tarjeta),
        };

    return MediPagina(
      ancho: 760,
      titulo: '¿Ya me lo tomé?',
      subtitulo: 'Lo que confirmaste hoy en MediHora',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          if (respuestas.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text('No tienes medicamentos activos.', textAlign: TextAlign.center, style: Tema.cuerpo(tamano: 17)),
            )
          else
            Text(
              pendientes == 0
                  ? 'Todo lo de hoy está al día.'
                  : '$pendientes ${pendientes == 1 ? 'medicamento tiene' : 'medicamentos tienen'} tomas sin confirmar.',
              style: Tema.subtitulo(tamano: 18),
            ),
          const SizedBox(height: 12),
          for (final r in respuestas)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Builder(builder: (context) {
                final (icono, color, fondo) = estilo(r.estado);
                return MediTarjeta(
                  color: fondo,
                  bordeColor: color.withValues(alpha: 0.4),
                  padding: const EdgeInsets.all(16),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Column(children: [
                      Icon(icono, color: color, size: 40),
                      const SizedBox(height: 8),
                      FotoPastilla(medicamentoId: r.medicamento.id, tamano: 44),
                    ]),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.medicamento.nombre, style: Tema.etiqueta(color: c.textoSuave, tamano: 14.5)),
                        Text(r.titulo, style: Tema.titulo(tamano: 22).copyWith(color: color)),
                        const SizedBox(height: 4),
                        Text(r.detalle, style: Tema.cuerpo(tamano: 16)),
                      ]),
                    ),
                  ]),
                );
              }),
            ),
          if (pendientes > 0) ...[
            const SizedBox(height: 6),
            BotonPrimario(
              texto: 'Ir a mi agenda de hoy',
              icono: Icons.event_note_rounded,
              onPressed: () => Navigator.of(context).pushNamed(rutaAgendaTomas),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'MediHora solo sabe lo que confirmas en la app. No te indica tomar ni repetir dosis.',
            textAlign: TextAlign.center,
            style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
          ),
        ],
      ),
    );
  }
}
