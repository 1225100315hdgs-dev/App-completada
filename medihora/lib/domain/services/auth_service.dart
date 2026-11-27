import '../entities/usuario.dart';
import '../value_objects/correo.dart';
import '../value_objects/rol.dart';

/// Resultado de entrar o registrarse.
class ResultadoAuth {
  const ResultadoAuth.ok(this.usuario)
      : error = null,
        mensaje = null;
  const ResultadoAuth.error(this.error)
      : usuario = null,
        mensaje = null;

  /// La cuenta se creó, pero falta confirmar el correo para entrar.
  const ResultadoAuth.pendiente(this.mensaje)
      : usuario = null,
        error = null;

  final Usuario? usuario;
  final String? error;
  final String? mensaje;
}

/// Datos del formulario de registro (sin la contraseña).
class DatosRegistro {
  const DatosRegistro({
    required this.nombre,
    required this.edad,
    required this.correo,
    required this.rol,
    required this.consentimientoEn,
    required this.zonaHoraria,
    this.fechaNacimiento,
  });

  final String nombre;
  final int edad;
  final Correo correo;
  final RolUsuario rol;
  final DateTime consentimientoEn;
  final String zonaHoraria;
  final DateTime? fechaNacimiento;
}

enum EventoAuth { sesionIniciada, sesionCerrada, recuperarContrasena }

/// Puerta de la autenticación. Tiene dos implementaciones:
///  - AuthLocal: cuentas guardadas en el dispositivo (modo demostración / sin conexión).
///  - AuthSupabase: Supabase Authentication (registro, sesión, recuperación por correo).
abstract class AuthService {
  bool get remoto;

  Stream<EventoAuth> get eventos;

  /// La cuenta con sesión abierta al iniciar la app (null si no hay).
  Future<Usuario?> sesionGuardada();

  Future<ResultadoAuth> iniciarSesion(Correo correo, String contrasena);

  Future<ResultadoAuth> registrar(DatosRegistro datos, String contrasena);

  Future<void> cerrarSesion();

  /// Envía el correo para recuperar la contraseña (solo Supabase).
  Future<String?> enviarRecuperacion(Correo correo);

  /// Pone una contraseña nueva. En Supabase requiere la sesión del enlace de recuperación.
  /// En local se identifica la cuenta por [correo].
  Future<String?> establecerContrasena(String nueva, {Correo? correo});

  Future<String?> cambiarContrasena(Usuario usuario, String actual, String nueva);

  /// Cambia el correo de acceso (en Supabase envía un correo de confirmación).
  Future<String?> cambiarCorreo(Usuario usuario, Correo nuevo);

  Future<String?> eliminarCuenta(Usuario usuario, String contrasena);
}

const int largoMinimoContrasena = 8;

/// Validación común de contraseñas nuevas.
String? validarContrasenaNueva(String c) {
  if (c.length < largoMinimoContrasena) {
    return 'La contraseña debe tener al menos $largoMinimoContrasena caracteres.';
  }
  if (!RegExp(r'[A-Za-z]').hasMatch(c) || !RegExp(r'\d').hasMatch(c)) {
    return 'Usa letras y números en tu contraseña.';
  }
  return null;
}
