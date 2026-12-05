import 'package:flutter/material.dart';

import '../core/ids.dart';
import '../domain/entities/cuidador.dart';
import '../domain/value_objects/contacto.dart';
import '../domain/value_objects/parentesco.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Formulario del PACIENTE: agregar o editar un cuidador.
/// Si recibe como argumento el id de un cuidador, lo edita.
/// Si el correo ya pertenece a una cuenta de Cuidador, se vincula solo:
/// el nombre se completa y ya no hace falta escribirlo.
class NuevoCuidadorScreen extends StatefulWidget {
  /// Crea [NuevoCuidadorScreen] con los datos indicados.
  const NuevoCuidadorScreen({super.key});

  @override
  State<NuevoCuidadorScreen> createState() => _NuevoCuidadorScreenState();
}

class _NuevoCuidadorScreenState extends State<NuevoCuidadorScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _parentesco = TextEditingController();
  final TextEditingController _contacto = TextEditingController();
  Cuidador? _editando;
  TipoContacto _tipo = TipoContacto.correo;
  bool _cargado = false;
  bool _guardando = false;
  bool _consentimiento = false;
  String? _errorConsentimiento;

  /// Qué información comparte el paciente con este cuidador.
  Set<PermisoCuidador> _permisos = {...permisosCuidadorPorDefecto};

  @override
  void initState() {
    super.initState();
    _contacto.addListener(_alEscribirContacto);
  }

  /// Si el correo ya es una cuenta de Cuidador y el nombre está vacío, lo completa.
  void _alEscribirContacto() {
    if (_tipo != TipoContacto.correo || !mounted) return;
    final cuenta = AppScope.leer(context).cuentaCuidador(_contacto.text);
    if (cuenta != null && _nombre.text.trim().isEmpty) {
      _nombre.text = cuenta.nombre;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cargado) return;
    _cargado = true;
    final id = ModalRoute.of(context)?.settings.arguments;
    if (id is! String) return;
    for (final c in AppScope.leer(context).cuidadores) {
      if (c.id == id) {
        _editando = c;
        _tipo = c.contacto.tipo;
        _nombre.text = c.nombre;
        _parentesco.text = c.parentesco.valor;
        _contacto.text = c.contacto.valor;
        _consentimiento = c.consentimiento;
        _permisos = {...c.permisos};
      }
    }
  }

  @override
  void dispose() {
    _contacto.removeListener(_alEscribirContacto);
    _nombre.dispose();
    _parentesco.dispose();
    _contacto.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final app = AppScope.leer(context);
    final u = app.usuario;
    final parentesco = Parentesco.tryParse(_parentesco.text);
    final contacto = Contacto.tryParse(_contacto.text);
    if (u == null || parentesco == null || contacto == null) return;
    if (!_consentimiento) {
      setState(() => _errorConsentimiento =
          'Necesitamos tu consentimiento para compartir información de tus tomas con esta persona.');
      return;
    }

    final cuenta = contacto.tipo == TipoContacto.correo
        ? app.cuentaCuidador(contacto.valor)
        : null;
    final escrito = _nombre.text.trim();
    final nombre = escrito.isNotEmpty ? escrito : (cuenta?.nombre ?? '');
    if (nombre.isEmpty) return;

    final nav = Navigator.of(context);
    final mensajes = ScaffoldMessenger.of(context);
    setState(() => _guardando = true);

    // Si el contacto es nuevo o cambió, se verifica con un código antes de habilitar avisos.
    final anterior = _editando;
    var verificado = anterior != null &&
        anterior.verificado &&
        anterior.contacto == contacto;
    if (!verificado) {
      verificado = await verificarContacto(context, contacto: contacto.valor);
      if (!mounted) return;
    }

    await app.guardarCuidador(
      Cuidador(
        id: anterior?.id ?? generarId(),
        usuarioId: u.id,
        nombre: nombre,
        parentesco: parentesco,
        contacto: contacto,
        consentimiento: true,
        verificado: verificado,
        permisos: _permisos,
      ),
    );
    nav.pop();
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(!verificado
              ? '$nombre se guardó, pero no recibirá avisos hasta verificar su contacto.'
              : (_editando == null ? '$nombre ya es tu cuidador.' : 'Cambios guardados.')),
        ),
      );
  }

  /// Aviso bajo el campo de contacto: ya tiene cuenta, o aún no.
  Widget _estadoCuenta(String texto) {
    if (_tipo != TipoContacto.correo) {
      return Text(
        'Se le avisará por teléfono cuando no confirmes una toma.',
        style: Tema.cuerpo(color: context.c.textoSuave, tamano: 14),
      );
    }
    final app = AppScope.of(context);
    final cuenta = app.cuentaCuidador(texto);
    if (cuenta != null) {
      return MediTarjeta(
        color: context.c.verdeSuave,
        bordeColor: context.c.verde.withAlpha(120),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.verified_user_outlined, color: context.c.verde),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${cuenta.nombre} ya tiene cuenta en MediHora. Recibirá las alertas '
                'dentro de la app y no necesitas escribir su nombre.',
                style: Tema.cuerpo(tamano: 14),
              ),
            ),
          ],
        ),
      );
    }
    return Text(
      'Si esa persona crea una cuenta de Cuidador con este correo, verá las '
      'alertas dentro de la app.',
      style: Tema.cuerpo(color: context.c.textoSuave, tamano: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediPagina(
      titulo: _editando == null ? 'Nuevo cuidador' : 'Editar cuidador',
      subtitulo: 'Alguien de confianza',
      accionSuperior: const BotonVolver(),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MediTarjeta(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('¿Cómo le avisamos?',
                        style: Tema.cuerpo(tamano: 15)
                            .copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    SegmentedButton<TipoContacto>(
                      segments: const [
                        ButtonSegment<TipoContacto>(
                          value: TipoContacto.correo,
                          label: Text('Correo'),
                          icon: Icon(Icons.mail_outline),
                        ),
                        ButtonSegment<TipoContacto>(
                          value: TipoContacto.telefono,
                          label: Text('Teléfono'),
                          icon: Icon(Icons.phone_outlined),
                        ),
                      ],
                      selected: {_tipo},
                      onSelectionChanged: (s) => setState(() => _tipo = s.first),
                    ),
                    const SizedBox(height: 16),
                    MediCampo(
                      etiqueta: _tipo == TipoContacto.correo ? 'Correo' : 'Teléfono',
                      controller: _contacto,
                      hint: _tipo == TipoContacto.correo
                          ? 'Ej. marta@correo.com'
                          : 'Ej. 5512345678',
                      icono: _tipo == TipoContacto.correo
                          ? Icons.mail_outline
                          : Icons.phone_outlined,
                      teclado: _tipo == TipoContacto.correo
                          ? TextInputType.emailAddress
                          : TextInputType.phone,
                      validator: (v) {
                        final c = Contacto.tryParse(v ?? '');
                        if (c == null || c.tipo != _tipo) {
                          return _tipo == TipoContacto.correo
                              ? 'Escribe un correo válido.'
                              : 'Escribe un teléfono de 10 a 15 dígitos.';
                        }
                        return null;
                      },
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _contacto,
                      builder: (context, valor, _) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _estadoCuenta(valor.text),
                      ),
                    ),
                    MediCampo(
                      etiqueta: 'Nombre',
                      controller: _nombre,
                      hint: 'Ej. Marta',
                      icono: Icons.person_outline,
                      validator: (v) {
                        final tieneCuenta = _tipo == TipoContacto.correo &&
                            AppScope.leer(context).cuentaCuidador(_contacto.text) != null;
                        if (tieneCuenta) return null;
                        return (v == null || v.trim().isEmpty)
                            ? 'Escribe su nombre.'
                            : null;
                      },
                    ),
                    MediCampo(
                      etiqueta: 'Parentesco',
                      controller: _parentesco,
                      hint: 'Ej. Hija, vecino, enfermera',
                      icono: Icons.family_restroom,
                      validator: (v) =>
                          Parentesco.tryParse(v ?? '') == null ? 'Escribe el parentesco.' : null,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _consentimiento,
                      onChanged: (v) => setState(() {
                        _consentimiento = v ?? false;
                        _errorConsentimiento = null;
                      }),
                      title: const Text(
                        'Autorizo que se le avise cuando no confirme una toma y que '
                        'vea el nombre de la medicina en esa alerta.',
                      ),
                    ),
                    if (_errorConsentimiento != null)
                      MensajeError(_errorConsentimiento!),
                    const SizedBox(height: 6),
                    Text('¿Qué información quieres compartir?', style: Tema.subtitulo(tamano: 16)),
                    Text(
                      'Puedes cambiarlo cuando quieras. Solo se comparte lo que marques.',
                      style: Tema.cuerpo(color: context.c.textoSuave, tamano: 13),
                    ),
                    for (final permiso in PermisoCuidador.values)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _permisos.contains(permiso),
                        title: Text(permiso.etiqueta),
                        onChanged: (v) => setState(() {
                          (v ?? false) ? _permisos.add(permiso) : _permisos.remove(permiso);
                        }),
                      ),
                    const SizedBox(height: 4),
                    BotonPrimario(
                      texto: _guardando ? 'Guardando...' : 'Guardar',
                      icono: Icons.check,
                      onPressed: _guardando ? null : _guardar,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
