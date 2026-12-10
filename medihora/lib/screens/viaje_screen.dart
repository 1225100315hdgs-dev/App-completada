import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../data/viaje_local.dart';
import '../domain/value_objects/viaje_guardado.dart';
import '../domain/services/plan_viaje.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import 'rutas.dart';

/// Pantalla «Preparar viaje» (nueva en la versión 2.6).
///
/// El paciente elige las fechas de salida y regreso; la app cuenta las tomas
/// que ya tiene programadas en esos días, le dice cuántas unidades de cada
/// medicamento debe llevar, si sus existencias alcanzan y le deja marcar lo que
/// ya empacó. No cambia horarios ni dosis.
class ViajeScreen extends StatefulWidget {
  /// Crea [ViajeScreen] con los datos indicados.
  const ViajeScreen({super.key, this.almacen = const ViajeLocal()});

  /// Dónde se guarda el viaje (en el teléfono).
  final ViajeLocal almacen;

  @override
  State<ViajeScreen> createState() => _ViajeScreenState();
}

class _ViajeScreenState extends State<ViajeScreen> {
  bool _cargado = false;
  ViajeGuardado? _viaje;

  late DateTime _salida;
  late DateTime _regreso;
  int _reserva = 2;

  @override
  void initState() {
    super.initState();
    final hoy = soloFecha(DateTime.now());
    _salida = sumarDias(hoy, 1);
    _regreso = sumarDias(hoy, 5);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_cargado) _cargar();
  }

  Future<void> _cargar() async {
    final usuario = AppScope.leer(context).usuario;
    if (usuario == null) return;
    final viaje = await widget.almacen.leer(usuario.id);
    if (!mounted) return;
    setState(() {
      _cargado = true;
      // Un viaje que ya terminó no se vuelve a mostrar.
      _viaje = viaje != null && !soloFecha(viaje.regreso).isBefore(soloFecha(DateTime.now())) ? viaje : null;
    });
  }

  Future<void> _elegirFecha({required bool salida}) async {
    final hoy = soloFecha(DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: salida ? _salida : (_regreso.isBefore(_salida) ? _salida : _regreso),
      firstDate: hoy,
      lastDate: sumarDias(hoy, 365),
      helpText: salida ? 'Día de salida' : 'Día de regreso',
    );
    if (d == null || !mounted) return;
    setState(() {
      if (salida) {
        _salida = d;
        if (_regreso.isBefore(d)) _regreso = d;
      } else {
        _regreso = d;
      }
    });
  }

  Future<void> _armar() async {
    final usuario = AppScope.leer(context).usuario;
    if (usuario == null) return;
    final errores = PlanViaje.validar(
      salida: _salida,
      regreso: _regreso,
      diasReserva: _reserva,
      ahora: DateTime.now(),
    );
    if (errores.isNotEmpty) {
      avisar(context, errores.first);
      return;
    }
    final viaje = ViajeGuardado(salida: _salida, regreso: _regreso, diasReserva: _reserva);
    await widget.almacen.guardar(usuario.id, viaje);
    if (!mounted) return;
    setState(() => _viaje = viaje);
  }

  Future<void> _marcar(String id, bool empacado) async {
    final usuario = AppScope.leer(context).usuario;
    final viaje = _viaje;
    if (usuario == null || viaje == null) return;
    final empacados = {...viaje.empacados};
    empacado ? empacados.add(id) : empacados.remove(id);
    final nuevo = viaje.copiarCon(empacados: empacados);
    setState(() => _viaje = nuevo);
    await widget.almacen.guardar(usuario.id, nuevo);
  }

  Future<void> _nuevoViaje() async {
    final usuario = AppScope.leer(context).usuario;
    if (usuario == null) return;
    await widget.almacen.borrar(usuario.id);
    if (!mounted) return;
    setState(() => _viaje = null);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final viaje = _viaje;
    return MediPagina(
      ancho: 760,
      titulo: 'Preparar viaje',
      subtitulo: 'Cuántos medicamentos llevar según tus horarios',
      accionSuperior: const BotonVolver(),
      child: !_cargado
          ? const Center(child: CircularProgressIndicator())
          : viaje == null
              ? _formulario(context)
              : _lista(
                  context,
                  PlanViaje.calcular(
                    salida: viaje.salida,
                    regreso: viaje.regreso,
                    diasReserva: viaje.diasReserva,
                    medicamentos: app.medicamentos,
                    ahora: DateTime.now(),
                  ),
                  viaje,
                ),
    );
  }

  Widget _fecha(BuildContext context, String etiqueta, DateTime valor, VoidCallback onTap) => MediTarjeta(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Icon(Icons.calendar_month_rounded, color: context.c.primario, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(etiqueta, style: Tema.etiqueta(color: context.c.textoSuave, tamano: 13.5)),
              Text(formatoFecha(valor), style: Tema.subtitulo(tamano: 20)),
            ]),
          ),
          const Icon(Icons.edit_calendar_rounded),
        ]),
      );

  Widget _formulario(BuildContext context) {
    final c = context.c;
    final dias = _regreso.difference(_salida).inDays + 1;
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Text(
          'Elige cuándo sales y cuándo regresas. MediHora cuenta las tomas que ya tienes '
          'programadas en esos días y te dice cuánto llevar de cada medicamento.',
          style: Tema.cuerpo(color: c.textoSuave, tamano: 15),
        ),
        const SizedBox(height: 16),
        _fecha(context, 'Salgo el', _salida, () => _elegirFecha(salida: true)),
        const SizedBox(height: 10),
        _fecha(context, 'Regreso el', _regreso, () => _elegirFecha(salida: false)),
        const SizedBox(height: 8),
        Text('$dias ${dias == 1 ? 'día' : 'días'} de viaje',
            textAlign: TextAlign.center, style: Tema.cuerpo(tamano: 15).copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        Text('Días de reserva: $_reserva', style: Tema.subtitulo(tamano: 17)),
        Text('Por si el regreso se retrasa. Se cuentan con tus mismos horarios.',
            style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
        Slider(
          value: _reserva.toDouble(),
          min: 0,
          max: PlanViaje.maxReserva.toDouble(),
          divisions: PlanViaje.maxReserva,
          label: '$_reserva',
          onChanged: (v) => setState(() => _reserva = v.round()),
        ),
        const SizedBox(height: 8),
        BotonPrimario(texto: 'Armar mi lista', icono: Icons.luggage_rounded, onPressed: _armar),
      ],
    );
  }

  Widget _lista(BuildContext context, PlanViaje plan, ViajeGuardado viaje) {
    final c = context.c;
    final empacados = viaje.empacados.where((id) => plan.items.any((i) => i.medicamentoId == id)).length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        MediTarjeta(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(Icons.luggage_rounded, color: c.primario, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Del ${formatoFecha(plan.salida)} al ${formatoFecha(plan.regreso)}',
                    style: Tema.subtitulo(tamano: 18)),
                Text('${plan.dias} días${plan.diasReserva > 0 ? ' + ${plan.diasReserva} de reserva' : ''}'
                    ' · $empacados de ${plan.items.length} empacados',
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 14.5)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        if (plan.porSurtir.isNotEmpty)
          MediTarjeta(
            color: c.rojoSuave,
            padding: const EdgeInsets.all(14),
            child: Text(
              'No te alcanza: ${plan.porSurtir.map((i) => i.nombre).join(', ')}. Surte antes de salir.',
              style: Tema.cuerpo(tamano: 15).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        if (plan.sinControl.isNotEmpty) ...[
          const SizedBox(height: 8),
          MediTarjeta(
            color: c.ambarSuave,
            padding: const EdgeInsets.all(14),
            child: Text(
              'Revisa a mano cuánto tienes de: ${plan.sinControl.map((i) => i.nombre).join(', ')} '
              '(no llevas control de existencias).',
              style: Tema.cuerpo(tamano: 14.5),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (plan.items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No tienes medicamentos activos para esas fechas.',
                textAlign: TextAlign.center, style: Tema.cuerpo(tamano: 16)),
          ),
        for (final i in plan.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MediTarjeta(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: CheckboxListTile(
                value: viaje.empacados.contains(i.medicamentoId),
                onChanged: (v) => _marcar(i.medicamentoId, v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(i.nombre, style: Tema.subtitulo(tamano: 18)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Llevar ${i.cantidadTexto}', style: Tema.cuerpo(tamano: 16).copyWith(fontWeight: FontWeight.w700)),
                  Text(
                    '${i.tomasViaje} tomas en el viaje'
                    '${i.tomasReserva > 0 ? ' + ${i.tomasReserva} de reserva' : ''}',
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 14),
                  ),
                  Text(
                    switch (i.estado) {
                      EstadoItemViaje.alcanza => 'Te alcanza (tienes ${PlanViaje.numero(i.existencias!)})',
                      EstadoItemViaje.falta =>
                        'Faltan ${PlanViaje.numero(i.faltante!)} (tienes ${PlanViaje.numero(i.existencias!)})',
                      EstadoItemViaje.sinControl => 'Sin control de existencias',
                    },
                    style: Tema.cuerpo(
                      tamano: 14,
                      color: switch (i.estado) {
                        EstadoItemViaje.alcanza => c.verde,
                        EstadoItemViaje.falta => c.rojo,
                        EstadoItemViaje.sinControl => c.textoSuave,
                      },
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ]),
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (plan.porSurtir.isNotEmpty) ...[
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(rutaFarmacia),
            icon: const Icon(Icons.local_pharmacy_rounded),
            label: const Text('Ir a Farmacia'),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          onPressed: () => Plataforma.compartirTexto(
            plan.textoCompartir(empacados: viaje.empacados),
            asunto: 'Medicamentos para mi viaje',
          ),
          icon: const Icon(Icons.ios_share_rounded),
          label: const Text('Compartir lista'),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _nuevoViaje,
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('Cambiar fechas'),
        ),
        const SizedBox(height: 8),
        Text(
          'La cuenta usa las dosis y horarios que ya registraste; no cambia tu tratamiento. '
          'Si tienes dudas sobre tus medicamentos en el viaje, consulta a tu médico.',
          textAlign: TextAlign.center,
          style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
        ),
      ],
    );
  }
}
