import 'package:flutter/material.dart';

import '../domain/services/patrones_cumplimiento.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Pantalla «Patrones de cumplimiento» de un paciente (nueva en la versión 2.8).
///
/// La usan el profesional de salud y el cuidador. Recibe el id del paciente
/// como argumento de la ruta y solo muestra datos si la cuenta tiene permiso.
class PatronesScreen extends StatefulWidget {
  /// Crea [PatronesScreen] con los datos indicados.
  const PatronesScreen({super.key});

  @override
  State<PatronesScreen> createState() => _PatronesScreenState();
}

class _PatronesScreenState extends State<PatronesScreen> {
  int _dias = 30;

  Widget _barra(BuildContext context, String etiqueta, ConteoTomas conteo) {
    final c = context.c;
    final p = conteo.porcentaje;
    final color = p == null ? c.textoSuave : (p >= 80 ? c.verde : (p >= 60 ? c.ambar : c.rojo));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(etiqueta, style: Tema.cuerpo(tamano: 15).copyWith(fontWeight: FontWeight.w600))),
          Text(p == null ? 'Sin tomas' : '$p % · ${conteo.tomadas}/${conteo.total}',
              style: Tema.cuerpo(tamano: 14, color: color).copyWith(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (p ?? 0) / 100,
            minHeight: 10,
            color: color,
            backgroundColor: c.borde,
            semanticsLabel: '$etiqueta: ${p ?? 0} por ciento',
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final id = ModalRoute.of(context)?.settings.arguments;
    final paciente = id is String ? app.pacientePorId(id) : null;
    if (paciente == null) {
      return const MediPagina(
        titulo: 'Patrones de cumplimiento',
        accionSuperior: BotonVolver(),
        child: Center(child: Text('Este paciente no te ha autorizado o retiró el acceso.')),
      );
    }
    final detalles = app.tomasDePaciente(paciente.id);
    final p = PatronesCumplimiento.calcular(
      tomas: [for (final d in detalles) d.toma],
      nombres: {for (final d in detalles) d.medicamento.id: d.medicamento.nombre},
      ahora: app.ahora,
      dias: _dias,
    );
    return MediPagina(
      ancho: 900,
      titulo: 'Patrones de cumplimiento',
      subtitulo: paciente.nombre,
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Wrap(spacing: 8, children: [
            for (final d in PatronesCumplimiento.opcionesDias)
              ChoiceChip(
                label: Text('Últimos $d días'),
                selected: _dias == d,
                onSelected: (_) => setState(() => _dias = d),
              ),
          ]),
          const SizedBox(height: 14),
          MediTarjeta(
            color: c.azulSuave,
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Lo más notable', style: Tema.subtitulo(tamano: 17)),
              const SizedBox(height: 6),
              for (final h in p.hallazgos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $h', style: Tema.cuerpo(tamano: 15.5)),
                ),
            ]),
          ),
          if (p.general.total > 0) ...[
            const SeccionTitulo('Por parte del día', icono: Icons.wb_twilight_rounded),
            MediTarjeta(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                for (final f in FranjaDia.values) _barra(context, f.etiqueta, p.porFranja[f]!),
              ]),
            ),
            const SeccionTitulo('Por día de la semana', icono: Icons.calendar_view_week_rounded),
            MediTarjeta(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                for (var i = 0; i < 7; i++) _barra(context, PatronesCumplimiento.nombresDia[i], p.porDiaSemana[i]),
              ]),
            ),
            const SeccionTitulo('Por medicamento', icono: Icons.medication_rounded),
            MediTarjeta(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                for (final m in p.porMedicamento) _barra(context, m.nombre, m.conteo),
              ]),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Solo describe lo registrado en la app. Cualquier cambio de horario o dosis lo decide '
            'el profesional de salud con el paciente.',
            textAlign: TextAlign.center,
            style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
          ),
        ],
      ),
    );
  }
}
