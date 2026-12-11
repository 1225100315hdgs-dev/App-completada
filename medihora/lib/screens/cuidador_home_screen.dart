import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/services/lista_surtido.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/encabezado.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/shell_navegacion.dart';
import '../presentation/widgets/tarjeta_paciente.dart';
import '../presentation/widgets/ui_kit.dart';
import 'rutas.dart';

/// Panel del FAMILIAR O CUIDADOR: alertas por dosis pendientes, estadísticas de
/// seguimiento y las personas que lo autorizaron.
class CuidadorHomeScreen extends StatelessWidget {
  /// Crea [CuidadorHomeScreen] con los datos indicados.
  const CuidadorHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final alertas = app.alertasRecibidas;
    final pendientes = alertas.where((a) => !a.alerta.atendida).toList();
    final atendidas = alertas.length - pendientes.length;
    final pacientes = app.pacientesPorSemaforo;
    final shell = ShellScope.maybeOf(context);
    final promedio = pacientes.isEmpty
        ? 0.0
        : pacientes.map((p) => app.cumplimientoDe(p.id)).reduce((a, b) => a + b) / pacientes.length;
    final dosisPendientesHoy = pacientes.fold<int>(
      0,
      (s, p) =>
          s +
          app
              .tomasDePaciente(p.id, dia: app.ahora)
              .where((d) => d.toma.estado.name == 'pendiente' && d.toma.fechaHoraProgramada.isBefore(app.ahora))
              .length,
    );

    final alerta = pendientes.isEmpty
        ? MediTarjeta(
            color: c.verdeSuave,
            bordeColor: c.verde.withAlpha(110),
            child: Row(
              children: [
                Icon(Icons.verified_rounded, color: c.verde, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Todo en orden', style: Tema.subtitulo(color: c.verde)),
                      Text('No tienes alertas pendientes.', style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                    ],
                  ),
                ),
              ],
            ),
          )
        : MediTarjeta(
            color: c.rojoSuave,
            bordeColor: c.rojo.withAlpha(110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.crisis_alert_rounded, color: c.rojo, size: 26),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Alerta sin atender', style: Tema.subtitulo(color: c.rojo, tamano: 17))),
                    if (pendientes.length > 1)
                      Pastilla(texto: '+${pendientes.length - 1} más', color: c.rojo, fondo: c.tarjeta),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${pendientes.first.paciente.nombre} no confirmó ${pendientes.first.medicamento.nombre}',
                  style: Tema.subtitulo(tamano: 19),
                ),
                Text(
                  '${formatoFecha(pendientes.first.toma.fechaHoraProgramada)} · '
                  '${formatoHora12(pendientes.first.toma.fechaHoraProgramada.hour, pendientes.first.toma.fechaHoraProgramada.minute)}',
                  style: Tema.cuerpo(color: c.textoSuave),
                ),
                const SizedBox(height: 14),
                BotonPrimario(
                  texto: 'Atender alerta',
                  icono: Icons.arrow_forward_rounded,
                  onPressed: () => Navigator.of(context)
                      .pushNamed(rutaAtenderAlerta, arguments: pendientes.first.alerta.id),
                ),
              ],
            ),
          );

    return MediPagina(
      ancho: 1100,
      encabezado: const EncabezadoSaludo(subtitulo: 'Familiar o cuidador'),
      child: RefreshIndicator(
        onRefresh: app.recargarDatos,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Aparecer(child: alerta),
            const SizedBox(height: 16),
            Aparecer(
              orden: 1,
              child: Cuadricula(
                anchoMinimo: 160,
                children: [
                  MediStat(
                    icono: Icons.pending_actions_rounded,
                    valor: pendientes.length,
                    etiqueta: 'Alertas sin atender',
                    color: c.rojo,
                    fondo: c.rojoSuave,
                    onTap: () => shell?.irA(1),
                  ),
                  MediStat(
                    icono: Icons.task_alt_rounded,
                    valor: atendidas,
                    etiqueta: 'Alertas atendidas',
                    color: c.verde,
                    fondo: c.verdeSuave,
                  ),
                  MediStat(
                    icono: Icons.schedule_rounded,
                    valor: dosisPendientesHoy,
                    etiqueta: 'Dosis pendientes hoy',
                    color: c.ambar,
                    fondo: c.ambarSuave,
                  ),
                  MediStat(
                    icono: Icons.insights_rounded,
                    valor: promedio.round(),
                    sufijo: '%',
                    etiqueta: 'Cumplimiento promedio',
                    color: c.primario,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Builder(builder: (context) {
              final surtido = ListaSurtido.generar([
                for (final p in pacientes)
                  MedicamentosDePaciente(
                      pacienteId: p.id, nombre: p.nombre, medicamentos: app.medicamentosDePaciente(p.id)),
              ]);
              return MediTarjeta(
                onTap: () => Navigator.of(context).pushNamed(rutaSurtidoCuidador),
                color: surtido.urgentes > 0 ? c.rojoSuave : null,
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Icon(Icons.local_pharmacy_rounded, color: surtido.urgentes > 0 ? c.rojo : c.verde, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Medicamentos por surtir', style: Tema.subtitulo(tamano: 17)),
                      Text(
                        surtido.items.isEmpty
                            ? 'Nada se acaba en los próximos 7 días.'
                            : '${surtido.items.length} se acaban en 7 días o menos'
                                '${surtido.urgentes > 0 ? ' (${surtido.urgentes} urgentes)' : ''}.',
                        style: Tema.cuerpo(tamano: 14.5, color: c.textoSuave),
                      ),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ]),
              );
            }),
            const SeccionTitulo('Personas a mi cuidado', icono: Icons.family_restroom_rounded),
            if (pacientes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Wrap(spacing: 14, runSpacing: 6, children: [
                  _leyenda(c.verde, 'Al día'),
                  _leyenda(c.ambar, 'Dosis por registrar'),
                  _leyenda(c.rojo, 'Dosis omitida'),
                ]),
              ),
            if (pacientes.isEmpty)
              MediTarjeta(
                child: Text(
                  'Todavía nadie te agregó como cuidador. Pide que usen el correo de tu cuenta '
                  '(${app.usuario?.correo.valor ?? ''}) al agregarte.',
                  style: Tema.cuerpo(color: c.textoSuave),
                ),
              )
            else
              Cuadricula(
                anchoMinimo: 420,
                maxColumnas: 2,
                children: [for (final p in pacientes) TarjetaPacienteVinculado(paciente: p)],
              ),
            const SizedBox(height: 16),
            Text(
              'Solo ves la información de las personas que te autorizaron. La app no sugiere '
              'dosis: ante cualquier duda, comunícate con su profesional de salud.',
              style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leyenda(Color color, String texto) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(texto, style: Tema.cuerpo(tamano: 13)),
      ]);
}
