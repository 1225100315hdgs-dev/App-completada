import 'package:flutter/material.dart';

import '../domain/services/detector_inactividad.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';
import 'rutas.dart';

/// Pantalla «Cuentas sin actividad» del administrador (nueva en la versión 2.8).
///
/// Lista a los pacientes con tratamiento activo que dejaron de registrar tomas,
/// para darles seguimiento. Solo muestra fechas, no medicamentos ni dosis.
class AdminInactividadScreen extends StatefulWidget {
  /// Crea [AdminInactividadScreen] con los datos indicados.
  const AdminInactividadScreen({super.key});

  @override
  State<AdminInactividadScreen> createState() => _AdminInactividadScreenState();
}

class _AdminInactividadScreenState extends State<AdminInactividadScreen> {
  int _dias = 7;
  bool _soloSeguimiento = true;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final esAdmin = app.usuario?.rol == RolUsuario.admin;
    final pacientes = app.usuarios.where((u) => u.rol == RolUsuario.paciente && u.activo);
    final resultado = !esAdmin
        ? const <ActividadPaciente>[]
        : DetectorInactividad.revisar(
            [
              for (final u in pacientes)
                DatosActividad(
                  pacienteId: u.id,
                  nombre: u.nombre,
                  tomas: [for (final d in app.tomasDePaciente(u.id)) d.toma],
                  medicamentosActivos: app.medicamentosDePaciente(u.id).where((m) => m.activo).length,
                ),
            ],
            app.ahora,
            dias: _dias,
          );
    final seguimiento = resultado.where((a) => a.requiereSeguimiento).toList();
    final mostrar = _soloSeguimiento ? seguimiento : resultado;

    return MediPagina(
      ancho: 900,
      titulo: 'Cuentas sin actividad',
      subtitulo: 'Pacientes con tratamiento que dejaron de registrar tomas',
      accionSuperior: const BotonVolver(),
      child: !esAdmin
          ? const Center(child: Text('Solo el administrador puede ver esta pantalla.'))
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Text('Sin registrar tomas desde hace:', style: Tema.subtitulo(tamano: 16)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  for (final d in DetectorInactividad.opcionesDias)
                    ChoiceChip(
                      label: Text('$d días o más'),
                      selected: _dias == d,
                      onSelected: (_) => setState(() => _dias = d),
                    ),
                ]),
                const SizedBox(height: 12),
                Cuadricula(anchoMinimo: 180, children: [
                  MediStat(
                    icono: Icons.person_off_rounded,
                    valor: seguimiento.length,
                    etiqueta: 'Requieren seguimiento',
                    color: c.rojo,
                    fondo: c.rojoSuave,
                  ),
                  MediStat(
                    icono: Icons.check_circle_rounded,
                    valor: resultado.where((a) => a.estado == EstadoActividad.activo).length,
                    etiqueta: 'Activos',
                    color: c.verde,
                    fondo: c.verdeSuave,
                  ),
                  MediStat(
                    icono: Icons.do_not_disturb_on_rounded,
                    valor: resultado.where((a) => a.estado == EstadoActividad.sinTratamiento).length,
                    etiqueta: 'Sin tratamiento activo',
                    color: c.azul,
                    fondo: c.azulSuave,
                  ),
                ]),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _soloSeguimiento,
                  onChanged: (v) => setState(() => _soloSeguimiento = v),
                  title: const Text('Mostrar solo los que requieren seguimiento'),
                ),
                if (mostrar.isEmpty)
                  MediTarjeta(
                    color: c.verdeSuave,
                    padding: const EdgeInsets.all(16),
                    child: Text('Ningún paciente lleva $_dias días o más sin registrar tomas.',
                        style: Tema.cuerpo(tamano: 15.5).copyWith(fontWeight: FontWeight.w600)),
                  ),
                for (final a in mostrar)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MediTarjeta(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.of(context).pushNamed(rutaEditarUsuario, arguments: a.pacienteId),
                      child: Row(children: [
                        Icon(
                          switch (a.estado) {
                            EstadoActividad.inactivo => Icons.hourglass_bottom_rounded,
                            EstadoActividad.nuncaRegistro => Icons.person_off_rounded,
                            EstadoActividad.activo => Icons.check_circle_rounded,
                            EstadoActividad.sinTratamiento => Icons.do_not_disturb_on_rounded,
                          },
                          color: a.requiereSeguimiento ? c.rojo : (a.estado == EstadoActividad.activo ? c.verde : c.azul),
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(a.nombre, style: Tema.subtitulo(tamano: 17)),
                            Text(a.descripcion, style: Tema.cuerpo(tamano: 14.5, color: c.textoSuave)),
                          ]),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ]),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  'Solo se usan fechas de registro; esta pantalla no muestra medicamentos ni datos de salud.',
                  textAlign: TextAlign.center,
                  style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
                ),
              ],
            ),
    );
  }
}
