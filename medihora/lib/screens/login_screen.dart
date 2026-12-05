import 'package:flutter/material.dart';

import '../data/datos_demo.dart';
import '../domain/value_objects/correo.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/ui_kit.dart';
import 'rutas.dart';

/// Acceso. En pantallas anchas muestra un panel de bienvenida a la izquierda.
class LoginScreen extends StatefulWidget {
  /// Crea [LoginScreen] con los datos indicados.
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _clave = TextEditingController();
  bool _oculta = true;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  /// Recuperar acceso.
  ///  - Supabase: se envía un enlace al correo; al abrirlo, la app pide la contraseña nueva.
  ///  - Local: se confirma el correo con un código (simulado) y se elige otra contraseña.
  Future<void> _recuperar() async {
    final app = AppScope.leer(context);
    final correo = _correo.text.trim();
    if (Correo.tryParse(correo) == null) {
      _avisar('Escribe arriba el correo de tu cuenta y vuelve a intentarlo.');
      return;
    }
    if (app.modoRemoto) {
      final error = await app.enviarRecuperacion(correo);
      if (!mounted) return;
      _avisar(error ?? 'Si $correo tiene cuenta, te enviamos un enlace para recuperar el acceso.');
      return;
    }
    if (!app.existeCorreo(correo)) {
      _avisar('No encontramos una cuenta con ese correo.');
      return;
    }
    final verificado = await verificarContacto(context, contacto: correo);
    if (!verificado || !mounted) return;
    final ok = await pedirClaves(
      context,
      titulo: 'Contraseña nueva',
      mensaje: 'Elige una contraseña nueva para $correo (mínimo 8 caracteres, con letras y números).',
      etiquetas: const ['Contraseña nueva', 'Repite la contraseña'],
      boton: 'Guardar',
      alConfirmar: (v) async {
        if (v[0] != v[1]) return 'Las contraseñas no coinciden.';
        return app.restablecerContrasena(correo, v[0]);
      },
    );
    if (ok && mounted) _avisar('Listo. Ya puedes entrar con tu contraseña nueva.');
  }

  Future<void> _entrar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final app = AppScope.leer(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    final error = await app.iniciarSesion(_correo.text, _clave.text);
    // Si salió bien, AuthGate cambia al panel y esta pantalla desaparece.
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _error = error;
    });
  }

  void _usarCuenta(String correo) {
    setState(() {
      _correo.text = correo;
      _clave.text = contrasenaDemo;
      _error = null;
    });
  }

  Widget _formulario(BuildContext context) {
    final c = context.c;
    final app = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!context.esAncho) ...[
          Center(
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(gradient: c.degradado, borderRadius: BorderRadius.circular(24)),
              child: const Icon(Icons.medication_rounded, size: 42, color: Colors.white),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Text('Bienvenido de nuevo', style: Tema.titulo(tamano: 28)),
        const SizedBox(height: 4),
        Text('Inicia sesión para continuar con tu cuidado.',
            style: Tema.cuerpo(color: c.textoSuave)),
        const SizedBox(height: 22),
        AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                  hint: 'Tu contraseña',
                  icono: Icons.lock_outline_rounded,
                  obscuro: _oculta,
                  validator: (v) => (v == null || v.isEmpty) ? 'Escribe tu contraseña.' : null,
                  sufijo: IconButton(
                    tooltip: _oculta ? 'Mostrar contraseña' : 'Ocultar contraseña',
                    onPressed: () => setState(() => _oculta = !_oculta),
                    icon: Icon(_oculta ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  ),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(onPressed: _recuperar, child: const Text('¿Olvidaste tu contraseña?')),
        ),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: Tema.rapida,
          child: _error == null ? const SizedBox.shrink() : MensajeError(_error!),
        ),
        BotonPrimario(
          texto: _enviando ? 'Entrando...' : 'Entrar',
          icono: _enviando ? null : Icons.login_rounded,
          onPressed: _enviando ? null : _entrar,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('¿No tienes cuenta?', style: Tema.cuerpo(color: c.textoSuave, tamano: 15)),
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed(rutaRegistro),
              child: const Text('Crear cuenta'),
            ),
          ],
        ),
        if (!app.modoRemoto) ...[
          const SizedBox(height: 10),
          MediTarjeta(
            color: c.primarioSuave,
            bordeColor: c.primario.withAlpha(60),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.science_outlined, color: c.primarioOscuro),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Modo demostración (sin servidor)',
                          style: Tema.subtitulo(tamano: 16, color: c.primarioOscuro)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Toca una cuenta de ejemplo. Contraseña: $contrasenaDemo',
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.elderly_rounded, size: 19),
                      label: const Text('Paciente'),
                      onPressed: () => _usarCuenta(correoPacienteDemo),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.volunteer_activism_rounded, size: 19),
                      label: const Text('Cuidador'),
                      onPressed: () => _usarCuenta(correoCuidadorDemo),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.medical_services_rounded, size: 19),
                      label: const Text('Profesional'),
                      onPressed: () => _usarCuenta(correoProfesionalDemo),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.admin_panel_settings_rounded, size: 19),
                      label: const Text('Administrador'),
                      onPressed: () => _usarCuenta(correoAdminDemo),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _panelMarca(BuildContext context) {
    Widget punto(IconData icono, String titulo, String texto) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(40),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: Tema.subtitulo(color: Colors.white, tamano: 17)),
                    Text(texto, style: Tema.cuerpo(color: Colors.white.withAlpha(215), tamano: 14.5)),
                  ],
                ),
              ),
            ],
          ),
        );
    return TarjetaHero(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17)),
                child: const Icon(Icons.medication_rounded, color: Tema.marca, size: 32),
              ),
              const SizedBox(width: 12),
              Text('MediHora', style: Tema.titulo(color: Colors.white, tamano: 30)),
            ],
          ),
          const SizedBox(height: 30),
          Text('Tu tratamiento,\na tiempo y en compañía.',
              style: Tema.titulo(color: Colors.white, tamano: 34)),
          const SizedBox(height: 30),
          punto(Icons.alarm_on_rounded, 'Recordatorios puntuales',
              'Horarios claros y avisos discretos para cada dosis.'),
          punto(Icons.family_restroom_rounded, 'Tu red de cuidado',
              'Familiares y profesionales autorizados te acompañan.'),
          punto(Icons.emoji_events_rounded, 'Progreso que motiva',
              'Puntos, rachas e insignias por tu constancia.'),
          punto(Icons.verified_user_rounded, 'Datos protegidos',
              'Tú decides quién ve tu información.'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final formulario = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Aparecer(child: _formulario(context)),
    );
    return Scaffold(
      backgroundColor: c.fondo,
      body: SafeArea(
        child: context.esAncho
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Expanded(child: _panelMarca(context)),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(32),
                          child: formulario,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
                  child: formulario,
                ),
              ),
      ),
    );
  }
}
