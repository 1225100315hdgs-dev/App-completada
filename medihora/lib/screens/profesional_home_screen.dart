import 'package:flutter/material.dart';

import '../domain/value_objects/semaforo.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/encabezado.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/shell_navegacion.dart';
import '../presentation/widgets/tarjeta_paciente.dart';
import '../presentation/widgets/ui_kit.dart';

/// Panel del PROFESIONAL DE SALUD: pacientes que lo autorizaron y su cumplimiento.
class ProfesionalHomeScreen extends StatefulWidget {
  /// Crea [ProfesionalHomeScreen] con los datos indicados.
  const ProfesionalHomeScreen({super.key});

  @override
  State<ProfesionalHomeScreen> createState() => _ProfesionalHomeScreenState();
}

class _ProfesionalHomeScreenState extends State<ProfesionalHomeScreen> {
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final todos = app.pacientesPorRiesgo;
    final pacientes = todos
        .where((p) => p.nombre.toLowerCase().contains(_busqueda.toLowerCase()))
        .toList();
    final cumplimientos = {for (final p in todos) p.id: app.cumplimientoDe(p.id)};
    final promedio =
        todos.isEmpty ? 0.0 : cumplimientos.values.reduce((a, b) => a + b) / todos.length;
    final enRiesgo = todos.where((p) => app.riesgoDe(p.id) == NivelRiesgo.alto).length;
    final observaciones = todos.fold<int>(0, (s, p) => s + app.observacionesDe(p.id).length);

    return MediPagina(
      ancho: 1100,
      encabezado: const EncabezadoSaludo(subtitulo: 'Profesional de salud'),
      child: RefreshIndicator(
        onRefresh: app.recargarDatos,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (!app.profesionalHabilitado)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: MediTarjeta(
                  color: c.ambarSuave,
                  bordeColor: c.ambar.withAlpha(90),
                  onTap: () => ShellScope.maybeOf(context)?.irA(2),
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Icon(Icons.verified_user_outlined, color: c.ambar),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        (app.miVerificacion?.tieneCedula ?? false)
                            ? 'Tu cédula está en revisión. Cuando el administrador la verifique podrás ver a tus pacientes.'
                            : 'Registra tu cédula profesional en Configuración para que el administrador la verifique.',
                        style: Tema.cuerpo(tamano: 14.5),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: c.ambar),
                  ]),
                ),
              ),
            Aparecer(
              child: Cuadricula(
                anchoMinimo: 160,
                children: [
                  MediStat(
                    icono: Icons.groups_rounded,
                    valor: todos.length,
                    etiqueta: 'Pacientes autorizados',
                    color: c.violeta,
                    fondo: c.violetaSuave,
                  ),
                  MediStat(
                    icono: Icons.insights_rounded,
                    valor: promedio.round(),
                    sufijo: '%',
                    etiqueta: 'Cumplimiento promedio (7 días)',
                  ),
                  MediStat(
                    icono: Icons.report_gmailerrorred_rounded,
                    valor: enRiesgo,
                    etiqueta: 'Requieren atención',
                    color: c.rojo,
                    fondo: c.rojoSuave,
                  ),
                  MediStat(
                    icono: Icons.sticky_note_2_rounded,
                    valor: observaciones,
                    etiqueta: 'Observaciones registradas',
                    color: c.azul,
                    fondo: c.azulSuave,
                  ),
                ],
              ),
            ),
            const SeccionTitulo('Mis pacientes (primero los que requieren atención)', icono: Icons.folder_shared_rounded),
            TextField(
              onChanged: (v) => setState(() => _busqueda = v),
              decoration: InputDecoration(
                hintText: 'Buscar paciente',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
            if (todos.isEmpty)
              MediTarjeta(
                child: Text(
                  'Aún ningún paciente te autorizó. Pide que te agreguen desde "Profesionales de '
                  'salud" con tu correo (${app.usuario?.correo.valor ?? ''}).',
                  style: Tema.cuerpo(color: c.textoSuave),
                ),
              )
            else if (pacientes.isEmpty)
              Text('No hay pacientes con ese nombre.', style: Tema.cuerpo(color: c.textoSuave))
            else
              Cuadricula(
                anchoMinimo: 420,
                maxColumnas: 2,
                children: [for (final p in pacientes) TarjetaPacienteVinculado(paciente: p)],
              ),
            const SizedBox(height: 16),
            Text(
              'Solo consultas la información que cada paciente autorizó. Los registros de dosis '
              'los hace el paciente; tú puedes dejar observaciones.',
              style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
            ),
          ],
        ),
      ),
    );
  }
}
