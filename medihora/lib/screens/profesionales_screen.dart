import 'dart:async';

import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/entities/vinculo_profesional.dart';
import '../domain/value_objects/correo.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/reporte_seguimiento.dart';
import '../presentation/widgets/ui_kit.dart';

/// El PACIENTE decide qué profesionales de salud pueden consultar su tratamiento
/// y ve las observaciones que le dejaron. Puede revocar el acceso en cualquier momento.
class ProfesionalesScreen extends StatelessWidget {
  /// Crea [ProfesionalesScreen] con los datos indicados.
  const ProfesionalesScreen({super.key});

  Future<void> _agregar(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FormularioProfesional(),
    );
  }

  Future<void> _revocar(BuildContext context, VinculoProfesional v) async {
    final app = AppScope.leer(context);
    final ok = await confirmar(
      context,
      titulo: 'Quitar acceso',
      mensaje: '${v.nombre ?? v.correoProfesional.valor} dejará de ver tu tratamiento. '
          'Las observaciones anteriores se conservan.',
      boton: 'Quitar acceso',
      peligro: true,
    );
    if (ok) await app.revocarProfesional(v.id);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final vinculos = app.misProfesionales;
    final observaciones = app.misObservaciones;
    return MediPagina(
      titulo: 'Profesionales de salud',
      subtitulo: 'Tú decides quién ve tu tratamiento',
      accionSuperior: const BotonVolver(),
      fab: MediFab(texto: 'Autorizar profesional', onPressed: () => _agregar(context)),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          MediTarjeta(
            color: c.violetaSuave,
            bordeColor: c.violeta.withAlpha(60),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.shield_rounded, color: c.violeta),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Un profesional autorizado puede consultar tus medicinas, horarios e historial, '
                    'y registrar observaciones si lo permites. No puede modificar tus registros.',
                    style: Tema.cuerpo(tamano: 14),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => mostrarReporteSeguimiento(context),
            icon: const Icon(Icons.report_problem_outlined),
            label: const Text('Reportar incidencia o pedir revisión'),
          ),
          const SeccionTitulo('Autorizados', icono: Icons.verified_user_rounded),
          if (vinculos.isEmpty)
            const SizedBox(
              height: 200,
              child: EstadoVacio(
                icono: Icons.medical_services_outlined,
                titulo: 'Aún no autorizas a nadie',
                mensaje: 'Agrega a tu médico o enfermera con su correo.',
              ),
            ),
          for (final v in vinculos) ...[
            MediTarjeta(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  AvatarIniciales(nombre: v.nombre ?? v.correoProfesional.valor, color: c.violeta),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.nombre ?? 'Profesional', style: Tema.subtitulo(tamano: 16)),
                        Text(
                          [v.especialidad, v.correoProfesional.valor].whereType<String>().join(' · '),
                          style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Desde ${formatoFecha(v.creadoEn)} · '
                          '${v.permiteObservaciones ? 'Puede dejar observaciones' : 'Solo consulta'}',
                          style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Quitar acceso',
                    onPressed: () => _revocar(context, v),
                    icon: Icon(Icons.person_remove_rounded, color: c.rojo),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SeccionTitulo('Observaciones recibidas', icono: Icons.sticky_note_2_rounded),
          if (observaciones.isEmpty)
            Text('Cuando un profesional registre una observación, aparecerá aquí.',
                style: Tema.cuerpo(color: c.textoSuave, tamano: 14))
          else
            for (final o in observaciones) ...[
              MediTarjeta(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.medical_services_rounded, size: 18, color: c.violeta),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(app.nombreDeUsuario(o.profesionalId),
                              style: Tema.subtitulo(tamano: 15, color: c.violeta)),
                        ),
                        Text(formatoFecha(o.fecha), style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(o.texto, style: Tema.cuerpo(tamano: 15)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _FormularioProfesional extends StatefulWidget {
  const _FormularioProfesional();

  @override
  State<_FormularioProfesional> createState() => _FormularioProfesionalState();
}

class _FormularioProfesionalState extends State<_FormularioProfesional> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _especialidad = TextEditingController();
  bool _observaciones = true;
  bool _consiente = false;
  bool _guardando = false;
  String? _error;
  String? _cuenta;
  Timer? _espera;

  @override
  void initState() {
    super.initState();
    _correo.addListener(_buscarCuenta);
  }

  @override
  void dispose() {
    _espera?.cancel();
    _correo.dispose();
    _nombre.dispose();
    _especialidad.dispose();
    super.dispose();
  }

  /// Muestra si el correo ya tiene cuenta de profesional (consulta segura al servidor).
  void _buscarCuenta() {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 500), () async {
      final texto = _correo.text;
      if (Correo.tryParse(texto) == null) {
        if (mounted) setState(() => _cuenta = null);
        return;
      }
      final nombre = await AppScope.leer(context).nombreDeCuenta(texto, RolUsuario.profesional);
      if (!mounted || texto != _correo.text) return;
      setState(() {
        _cuenta = nombre;
        if (nombre != null && _nombre.text.trim().isEmpty) _nombre.text = nombre;
      });
    });
  }

  Future<void> _guardar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!_consiente) {
      setState(() => _error = 'Confirma que autorizas compartir tu información con este profesional.');
      return;
    }
    final app = AppScope.leer(context);
    final nav = Navigator.of(context);
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await app.agregarProfesional(
      correo: _correo.text,
      nombre: _nombre.text,
      especialidad: _especialidad.text,
      permiteObservaciones: _observaciones,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _guardando = false;
        _error = error;
      });
      return;
    }
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 0, 22, MediaQuery.viewInsetsOf(context).bottom + 22),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Autorizar profesional', style: Tema.titulo(tamano: 22)),
              const SizedBox(height: 14),
              MediCampo(
                etiqueta: 'Correo del profesional',
                controller: _correo,
                icono: Icons.alternate_email_rounded,
                teclado: TextInputType.emailAddress,
                validator: (v) => Correo.tryParse(v ?? '') == null ? 'Escribe un correo válido.' : null,
              ),
              AnimatedSwitcher(
                duration: Tema.rapida,
                child: _cuenta == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Icon(Icons.verified_rounded, color: c.verde, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text('$_cuenta ya tiene cuenta de profesional en MediHora.',
                                  style: Tema.cuerpo(color: c.verde, tamano: 13.5)),
                            ),
                          ],
                        ),
                      ),
              ),
              MediCampo(etiqueta: 'Nombre (opcional)', controller: _nombre, icono: Icons.badge_outlined),
              MediCampo(
                etiqueta: 'Especialidad (opcional)',
                controller: _especialidad,
                icono: Icons.local_hospital_outlined,
                hint: 'Ej. Medicina familiar',
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _observaciones,
                onChanged: (v) => setState(() => _observaciones = v),
                title: const Text('Permitir que registre observaciones'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _consiente,
                onChanged: (v) => setState(() => _consiente = v ?? false),
                title: const Text('Autorizo que consulte mis medicinas, horarios e historial.'),
              ),
              if (_error != null) MensajeError(_error!),
              BotonPrimario(
                texto: _guardando ? 'Guardando...' : 'Autorizar',
                icono: Icons.verified_user_rounded,
                onPressed: _guardando ? null : _guardar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
