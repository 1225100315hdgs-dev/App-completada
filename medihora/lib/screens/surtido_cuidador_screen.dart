import 'package:flutter/material.dart';

import '../domain/services/lista_surtido.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Pantalla «Medicamentos por surtir» del cuidador (nueva en la versión 2.8).
///
/// Junta los medicamentos que se están acabando de todas las personas a su
/// cuidado para comprarlos en una sola visita a la farmacia.
class SurtidoCuidadorScreen extends StatefulWidget {
  /// Crea [SurtidoCuidadorScreen] con los datos indicados.
  const SurtidoCuidadorScreen({super.key});

  @override
  State<SurtidoCuidadorScreen> createState() => _SurtidoCuidadorScreenState();
}

class _SurtidoCuidadorScreenState extends State<SurtidoCuidadorScreen> {
  int _dias = 7;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final lista = ListaSurtido.generar(
      [
        for (final p in app.pacientesACargo)
          MedicamentosDePaciente(pacienteId: p.id, nombre: p.nombre, medicamentos: app.medicamentosDePaciente(p.id)),
      ],
      diasLimite: _dias,
    );
    return MediPagina(
      ancho: 800,
      titulo: 'Medicamentos por surtir',
      subtitulo: 'De todas las personas a tu cuidado, en una sola lista',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Text('Mostrar los que se acaban en:', style: Tema.subtitulo(tamano: 16)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final d in ListaSurtido.opcionesDias)
              ChoiceChip(
                label: Text('$d días o menos'),
                selected: _dias == d,
                onSelected: (_) => setState(() => _dias = d),
              ),
          ]),
          const SizedBox(height: 16),
          if (app.pacientesACargo.isEmpty)
            Text('Todavía nadie te agregó como cuidador.', style: Tema.cuerpo(color: c.textoSuave, tamano: 15))
          else if (lista.items.isEmpty)
            MediTarjeta(
              color: c.verdeSuave,
              padding: const EdgeInsets.all(16),
              child: Text('Nada por surtir: a todos les alcanzan sus medicamentos más de $_dias días.',
                  style: Tema.cuerpo(tamano: 16).copyWith(fontWeight: FontWeight.w600)),
            )
          else ...[
            Text(
              '${lista.items.length} por surtir'
              '${lista.urgentes > 0 ? ' · ${lista.urgentes} se acaban en 3 días o menos' : ''}',
              style: Tema.subtitulo(tamano: 17),
            ),
            const SizedBox(height: 10),
            for (final i in lista.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: MediTarjeta(
                  color: i.urgente ? c.rojoSuave : null,
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Icon(i.agotado ? Icons.error_rounded : Icons.medication_rounded,
                        color: i.urgente ? c.rojo : c.primario, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(i.medicamento, style: Tema.subtitulo(tamano: 17)),
                        Text('${i.paciente} · ${i.descripcion}', style: Tema.cuerpo(tamano: 15)),
                      ]),
                    ),
                  ]),
                ),
              ),
          ],
          if (lista.sinControl.isNotEmpty) ...[
            const SizedBox(height: 8),
            MediTarjeta(
              color: c.ambarSuave,
              padding: const EdgeInsets.all(14),
              child: Text(
                'Sin control de existencias (revísalos a mano): ${lista.sinControl.join(', ')}.',
                style: Tema.cuerpo(tamano: 14.5),
              ),
            ),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: lista.items.isEmpty
                ? null
                : () => Plataforma.compartirTexto(lista.textoCompartir(), asunto: 'Medicamentos por surtir'),
            icon: const Icon(Icons.ios_share_rounded),
            label: const Text('Compartir lista'),
          ),
          const SizedBox(height: 10),
          Text(
            'Los días se calculan con las existencias y horarios que registró cada persona.',
            textAlign: TextAlign.center,
            style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
          ),
        ],
      ),
    );
  }
}
