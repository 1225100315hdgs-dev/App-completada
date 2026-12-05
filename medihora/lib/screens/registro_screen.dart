import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/services/auth_service.dart';
import '../domain/value_objects/correo.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Registro: tipo de usuario, datos básicos, contraseña segura y consentimiento.
class RegistroScreen extends StatefulWidget {
  /// Crea [RegistroScreen] con los datos indicados.
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _edad = TextEditingController();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _clave = TextEditingController();
  final TextEditingController _repetir = TextEditingController();
  DateTime? _nacimiento;
  RolUsuario _rol = RolUsuario.paciente;
  bool _oculta = true;
  bool _enviando = false;
  bool _consiente = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _clave.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nombre.dispose();
    _edad.dispose();
    _correo.dispose();
    _clave.dispose();
    _repetir.dispose();
    super.dispose();
  }

  Future<void> _elegirNacimiento() async {
    final ahora = AppScope.leer(context).ahora;
    final elegida = await showDatePicker(
      context: context,
      initialDate: _nacimiento ?? DateTime(ahora.year - 40, 1, 1),
      firstDate: DateTime(ahora.year - 120, 1, 1),
      lastDate: ahora,
      helpText: 'Fecha de nacimiento',
    );
    if (elegida == null || !mounted) return;
    setState(() {
      _nacimiento = elegida;
      _edad.text = formatoFecha(elegida);
    });
  }

  Future<void> _crear() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!_consiente) {
      setState(() => _error =
          'Para crear tu cuenta debes aceptar el tratamiento de tus datos personales y de salud.');
      return;
    }
    final app = AppScope.leer(context);
    final nav = Navigator.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    final error = await app.registrar(
      nombre: _nombre.text,
      fechaNacimiento: _nacimiento,
      correo: _correo.text,
      contrasena: _clave.text,
      rol: _rol,
      consentimiento: _consiente,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _enviando = false;
        _error = error;
      });
      return;
    }
    final aviso = app.avisoRegistro;
    if (aviso != null) {
      // Supabase pidió confirmar el correo antes de entrar.
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(Icons.mark_email_read_rounded, color: context.c.primario, size: 40),
          title: const Text('Revisa tu correo'),
          content: Text(aviso),
          actions: [
            FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Entendido')),
          ],
        ),
      );
      if (!mounted) return;
    }
    // Con la sesión abierta, AuthGate muestra el panel. Se cierra esta pantalla.
    nav.popUntil((ruta) => ruta.isFirst);
  }

  /// 0 a 4 según largo, letras, números y símbolos.
  int _fuerza(String c) {
    var p = 0;
    if (c.length >= largoMinimoContrasena) p++;
    if (RegExp(r'[A-Za-z]').hasMatch(c) && RegExp(r'\d').hasMatch(c)) p++;
    if (RegExp(r'[A-Z]').hasMatch(c) && RegExp(r'[a-z]').hasMatch(c)) p++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(c) || c.length >= 12) p++;
    return p;
  }

  Widget _medidorClave() {
    final c = context.c;
    final f = _fuerza(_clave.text);
    final colores = [c.rojo, c.rojo, c.ambar, c.verde, c.verde];
    final textos = ['Muy débil', 'Débil', 'Aceptable', 'Segura', 'Muy segura'];
    if (_clave.text.isEmpty) return const SizedBox(height: 4);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, top: 0),
      child: Row(
        children: [
          Expanded(child: BarraProgreso(valor: (f + 1) / 5, color: colores[f], alto: 6)),
          const SizedBox(width: 10),
          Text(textos[f], style: Tema.etiqueta(color: colores[f])),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MediPagina(
      titulo: 'Crear cuenta',
      subtitulo: 'Solo te tomará un minuto',
      accionSuperior: const BotonVolver(),
      ancho: 640,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('¿Cómo usarás MediHora?', style: Tema.subtitulo(tamano: 17)),
              const SizedBox(height: 10),
              for (final r in RolUsuarioX.registrables)
                _OpcionRol(rol: r, seleccionado: _rol == r, onTap: () => setState(() => _rol = r)),
              const SizedBox(height: 8),
              MediTarjeta(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MediCampo(
                      etiqueta: 'Nombre completo',
                      controller: _nombre,
                      hint: 'Cómo te llamas',
                      icono: Icons.badge_outlined,
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return 'Escribe tu nombre.';
                        if (t.length > 80) return 'Escribe un nombre más corto.';
                        return null;
                      },
                    ),
                    MediCampo(
                      etiqueta: 'Fecha de nacimiento',
                      controller: _edad,
                      hint: 'Toca para elegir',
                      icono: Icons.cake_outlined,
                      soloLectura: true,
                      onTap: _elegirNacimiento,
                      validator: (_) => _nacimiento == null ? 'Elige tu fecha de nacimiento.' : null,
                    ),
                    MediCampo(
                      etiqueta: 'Correo',
                      controller: _correo,
                      hint: 'nombre@correo.com',
                      icono: Icons.alternate_email_rounded,
                      teclado: TextInputType.emailAddress,
                      validator: (v) =>
                          Correo.tryParse(v ?? '') == null ? 'Escribe un correo válido.' : null,
                    ),
                    MediCampo(
                      etiqueta: 'Contraseña',
                      controller: _clave,
                      hint: 'Mínimo $largoMinimoContrasena caracteres con letras y números',
                      icono: Icons.lock_outline_rounded,
                      obscuro: _oculta,
                      validator: (v) => validarContrasenaNueva(v ?? ''),
                      sufijo: IconButton(
                        tooltip: _oculta ? 'Mostrar contraseña' : 'Ocultar contraseña',
                        onPressed: () => setState(() => _oculta = !_oculta),
                        icon: Icon(_oculta ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                    ),
                    _medidorClave(),
                    MediCampo(
                      etiqueta: 'Repite tu contraseña',
                      controller: _repetir,
                      hint: 'Otra vez la contraseña',
                      icono: Icons.lock_outline_rounded,
                      obscuro: _oculta,
                      validator: (v) => v != _clave.text ? 'Las contraseñas no coinciden.' : null,
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: c.campo,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _consiente ? c.primario : c.borde),
                      ),
                      child: CheckboxListTile(
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _consiente,
                        onChanged: (v) => setState(() => _consiente = v ?? false),
                        title: Text(
                          'Acepto el tratamiento de mis datos personales y de salud',
                          style: Tema.cuerpo(tamano: 15).copyWith(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Tus datos se guardan cifrados y solo los ven las personas que tú '
                          'autorices. Puedes revocar el acceso cuando quieras. MediHora no '
                          'sustituye las indicaciones de un profesional de salud.',
                          style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: Tema.rapida,
                      child: _error == null ? const SizedBox.shrink() : MensajeError(_error!),
                    ),
                    BotonPrimario(
                      texto: _enviando ? 'Creando...' : 'Crear cuenta',
                      icono: _enviando ? null : Icons.check_rounded,
                      onPressed: _enviando ? null : _crear,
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

/// Opción tocable para elegir el tipo de usuario.
class _OpcionRol extends StatelessWidget {
  const _OpcionRol({required this.rol, required this.seleccionado, required this.onTap});

  final RolUsuario rol;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = colorDeRol(context, rol);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: seleccionado,
        label: '${rol.etiqueta}. ${rol.descripcion}',
        child: MediTarjeta(
          onTap: onTap,
          color: seleccionado ? color.withAlpha(context.esOscuro ? 40 : 22) : c.tarjeta,
          bordeColor: seleccionado ? color : null,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withAlpha(context.esOscuro ? 60 : 30),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(iconoDeRol(rol), size: 26, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rol.etiqueta, style: Tema.subtitulo(tamano: 17)),
                    Text(rol.descripcion, style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: Tema.rapida,
                child: Icon(
                  seleccionado ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                  key: ValueKey(seleccionado),
                  color: seleccionado ? color : c.borde,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
