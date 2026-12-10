import 'package:flutter/material.dart';

import '../data/ficha_emergencia_local.dart';
import '../domain/services/tarjeta_emergencia.dart';
import '../domain/value_objects/ficha_emergencia.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/codigo_qr.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Pantalla de la tarjeta de emergencia médica (nueva en la versión 2.5).
///
/// Muestra, con letra grande, los datos que el paciente decidió compartir en una
/// urgencia (tipo de sangre, alergias, padecimientos, contacto y medicamentos
/// activos) y un código QR que cualquier cámara lee sin internet ni la app.
class TarjetaEmergenciaScreen extends StatefulWidget {
  /// Crea [TarjetaEmergenciaScreen] con los datos indicados.
  const TarjetaEmergenciaScreen({super.key, this.almacen = const FichaEmergenciaLocal()});

  /// Dónde se guarda la ficha (en el teléfono).
  final FichaEmergenciaLocal almacen;

  @override
  State<TarjetaEmergenciaScreen> createState() => _TarjetaEmergenciaScreenState();
}

class _TarjetaEmergenciaScreenState extends State<TarjetaEmergenciaScreen> {
  FichaEmergencia? _ficha;
  bool _editando = false;

  final _form = GlobalKey<FormState>();
  final _alergias = TextEditingController();
  final _padecimientos = TextEditingController();
  final _contactoNombre = TextEditingController();
  final _contactoTelefono = TextEditingController();
  final _notas = TextEditingController();
  String? _tipoSangre;
  bool _incluirMedicamentos = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ficha == null) _cargar();
  }

  Future<void> _cargar() async {
    final usuario = AppScope.leer(context).usuario;
    if (usuario == null) return;
    final ficha = await widget.almacen.leer(usuario.id);
    if (!mounted) return;
    setState(() {
      _ficha = ficha;
      _editando = ficha.estaVacia;
      _llenarFormulario(ficha);
    });
  }

  void _llenarFormulario(FichaEmergencia f) {
    _tipoSangre = f.tipoSangre;
    _alergias.text = f.alergias;
    _padecimientos.text = f.padecimientos;
    _contactoNombre.text = f.contactoNombre;
    _contactoTelefono.text = f.contactoTelefono;
    _notas.text = f.notas;
    _incluirMedicamentos = f.incluirMedicamentos;
  }

  /// Si el paciente ya tiene un cuidador verificado, lo propone como contacto.
  void _usarCuidador() {
    final cuidadores = AppScope.leer(context).cuidadores.where((x) => x.consentimiento).toList();
    if (cuidadores.isEmpty) {
      avisar(context, 'Aún no tienes cuidadores registrados.');
      return;
    }
    final cuidador = cuidadores.first;
    setState(() {
      _contactoNombre.text = cuidador.nombre;
      _contactoTelefono.text = cuidador.contacto.valor;
    });
  }

  Future<void> _guardar() async {
    final usuario = AppScope.leer(context).usuario;
    if (usuario == null) return;
    final nueva = FichaEmergencia(
      tipoSangre: _tipoSangre,
      alergias: _alergias.text.trim(),
      padecimientos: _padecimientos.text.trim(),
      contactoNombre: _contactoNombre.text.trim(),
      contactoTelefono: _contactoTelefono.text.trim(),
      notas: _notas.text.trim(),
      incluirMedicamentos: _incluirMedicamentos,
      actualizada: DateTime.now(),
    );
    final errores = nueva.validar();
    if (errores.isNotEmpty) {
      avisar(context, errores.first);
      return;
    }
    await widget.almacen.guardar(usuario.id, nueva);
    if (!mounted) return;
    setState(() {
      _ficha = nueva;
      _editando = false;
    });
    avisar(context, 'Listo, tu tarjeta de emergencia está actualizada.');
  }

  @override
  void dispose() {
    for (final c in [_alergias, _padecimientos, _contactoNombre, _contactoTelefono, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final usuario = app.usuario;
    final ficha = _ficha;
    return MediPagina(
      ancho: 760,
      titulo: 'Tarjeta de emergencia',
      subtitulo: 'Tus datos importantes para una urgencia, listos para mostrar',
      accionSuperior: const BotonVolver(),
      child: usuario == null || ficha == null
          ? const Center(child: CircularProgressIndicator())
          : _editando
              ? _formulario(context)
              : _vista(context, GeneradorTarjetaEmergencia.generar(
                  nombrePaciente: usuario.nombre,
                  edad: usuario.edad,
                  ficha: ficha,
                  medicamentos: app.medicamentos,
                  ahora: DateTime.now(),
                ), ficha),
    );
  }

  Widget _vista(BuildContext context, TarjetaEmergencia t, FichaEmergencia ficha) {
    final c = context.c;
    final telefono = ficha.telefonoNormalizado;
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (!t.completa)
          MediTarjeta(
            color: c.ambarSuave,
            padding: const EdgeInsets.all(14),
            child: Text(
              'Te falta: ${t.faltantes.join(', ')}.',
              style: Tema.cuerpo(tamano: 15).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        const SizedBox(height: 12),
        MediTarjeta(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: c.rojo,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(children: [
                  const Icon(Icons.emergency_rounded, color: Colors.white, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('EMERGENCIA MÉDICA',
                        style: Tema.subtitulo(color: Colors.white, tamano: 20).copyWith(letterSpacing: 1)),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.nombre, style: Tema.titulo(tamano: 24)),
                    const SizedBox(height: 12),
                    for (final d in t.datos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.etiqueta, style: Tema.etiqueta(color: c.textoSuave, tamano: 13.5)),
                          Text(d.valor, style: Tema.subtitulo(tamano: 19)),
                        ]),
                      ),
                    if (t.medicamentos.isNotEmpty) ...[
                      Text('Medicamentos que toma', style: Tema.etiqueta(color: c.textoSuave, tamano: 13.5)),
                      for (final m in t.medicamentos) Text('• $m', style: Tema.cuerpo(tamano: 17)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: CodigoQr(
            datos: t.textoQr,
            tamano: 230,
            semanticas: 'Código QR con tu tarjeta de emergencia',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Cualquier persona puede leer este código con la cámara de su teléfono, sin internet y sin instalar MediHora.'
          '${t.medicamentosOmitidos > 0 ? ' Por espacio, ${t.medicamentosOmitidos} medicamento(s) solo aparecen en la app.' : ''}',
          textAlign: TextAlign.center,
          style: Tema.cuerpo(color: c.textoSuave, tamano: 14),
        ),
        const SizedBox(height: 16),
        if (telefono != null) ...[
          BotonPrimario(
            texto: 'Llamar a ${ficha.contactoNombre}',
            icono: Icons.call_rounded,
            onPressed: () => Plataforma.llamar(telefono),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: () => Plataforma.compartirTexto(t.textoQr, asunto: 'Tarjeta de emergencia'),
          icon: const Icon(Icons.ios_share_rounded),
          label: const Text('Compartir tarjeta'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _llenarFormulario(ficha);
            _editando = true;
          }),
          icon: const Icon(Icons.edit_rounded),
          label: const Text('Editar mis datos'),
        ),
        const SizedBox(height: 12),
        Text(
          'Estos datos se guardan solo en tu teléfono. Salen de él únicamente si tú compartes la tarjeta.',
          textAlign: TextAlign.center,
          style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
        ),
      ],
    );
  }

  Widget _formulario(BuildContext context) {
    final c = context.c;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Text(
            'Escribe solo lo que quieras que vea quien te atienda en una urgencia. Todo es opcional.',
            style: Tema.cuerpo(color: c.textoSuave, tamano: 15),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String?>(
            initialValue: _tipoSangre,
            decoration: const InputDecoration(
              labelText: 'Tipo de sangre',
              prefixIcon: Icon(Icons.bloodtype_rounded),
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('No lo sé')),
              for (final t in FichaEmergencia.tiposSangre) DropdownMenuItem<String?>(value: t, child: Text(t)),
            ],
            onChanged: (v) => setState(() => _tipoSangre = v),
          ),
          const SizedBox(height: 16),
          MediCampo(
            etiqueta: 'Alergias',
            hint: 'Por ejemplo: Penicilina. Si no tienes, escribe «Ninguna».',
            controller: _alergias,
            icono: Icons.warning_amber_rounded,
            maxLineas: 2,
          ),
          MediCampo(
            etiqueta: 'Padecimientos importantes',
            hint: 'Por ejemplo: Diabetes tipo 2, hipertensión',
            controller: _padecimientos,
            icono: Icons.monitor_heart_outlined,
            maxLineas: 2,
          ),
          MediCampo(
            etiqueta: 'Contacto de emergencia',
            hint: 'Nombre y parentesco, por ejemplo: Ana (hija)',
            controller: _contactoNombre,
            icono: Icons.person_rounded,
          ),
          MediCampo(
            etiqueta: 'Teléfono del contacto',
            hint: '10 dígitos',
            controller: _contactoTelefono,
            icono: Icons.call_rounded,
            teclado: TextInputType.phone,
            validator: (v) => (v ?? '').trim().isEmpty || FichaEmergencia.normalizarTelefono(v!) != null
                ? null
                : 'El teléfono debe tener 10 dígitos.',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _usarCuidador,
              icon: const Icon(Icons.family_restroom_rounded),
              label: const Text('Usar a mi cuidador'),
            ),
          ),
          MediCampo(
            etiqueta: 'Notas',
            hint: 'Por ejemplo: Usa marcapasos',
            controller: _notas,
            icono: Icons.notes_rounded,
            maxLineas: 2,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _incluirMedicamentos,
            onChanged: (v) => setState(() => _incluirMedicamentos = v),
            title: const Text('Mostrar mis medicamentos activos'),
            subtitle: const Text('Se toman de tu lista de medicamentos; no tienes que escribirlos.'),
          ),
          const SizedBox(height: 12),
          BotonPrimario(
            texto: 'Guardar tarjeta',
            icono: Icons.save_rounded,
            onPressed: () {
              if (_form.currentState?.validate() ?? true) _guardar();
            },
          ),
          if (!(_ficha?.estaVacia ?? true)) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: () => setState(() => _editando = false), child: const Text('Cancelar')),
          ],
        ],
      ),
    );
  }
}
