import 'package:flutter/material.dart';

import '../../domain/value_objects/resumen_agua.dart';
import '../app_scope.dart';
import '../tema.dart';
import 'componentes.dart';

/// Resumen del agua de hoy en la pantalla "Hoy", con un botón para sumar un vaso.
/// Si además ya se tomaron todas las medicinas, celebra el "Día completo".
class TarjetaAgua extends StatelessWidget {
  /// Crea [TarjetaAgua] con los datos indicados.
  const TarjetaAgua({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final app = AppScope.of(context);
    final r = app.resumenAguaDe(app.ahora);
    final color = r.cumplida ? c.verde : c.primario;
    final completo = app.diaCompleto;

    return MediTarjeta(
      color: r.cumplida ? c.verdeSuave : c.tarjeta,
      bordeColor: color.withAlpha(90),
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.primarioSuave,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.water_drop, color: color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Agua de hoy', style: Tema.subtitulo(tamano: 18)),
                    Text(
                      '${r.consumidoMl} de ${r.metaMl} ml',
                      style: Tema.cuerpo(color: c.textoSuave, tamano: 15),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => app.registrarAgua(vasoMl),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: c.sobrePrimario,
                  minimumSize: const Size(0, 48),
                ),
                icon: const Icon(Icons.add, size: 22),
                label: const Text('Vaso'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: r.progreso,
                minHeight: 10,
                backgroundColor: c.primarioSuave,
                color: color,
              ),
            ),
          ),
          if (completo) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.emoji_events, color: c.verde, size: 22),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '¡Día completo! Medicinas y agua al día.',
                    style: Tema.cuerpo(color: c.verde, tamano: 15)
                        .copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
