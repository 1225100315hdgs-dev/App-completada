import '../entities/usuario.dart';
import '../value_objects/correo.dart';
import '../value_objects/rol.dart';

/// Resultado de entrar o registrarse.
class ResultadoAuth {
  /// Crea [ResultadoAuth] ok.
  const ResultadoAuth.ok(this.usuario)
      : error = null,
        mensaje = null;
  /// Crea [ResultadoAuth] error.
  const ResultadoAuth.error(this.error)
      : usuario = null,
        mensaje = null;

  /// La cuenta se creó, pero falta confirmar el correo para entrar.
  const ResultadoAuth.pendiente(this.mensaje)
      : usuario = null,
        error = null;

  /// Usuario de [ResultadoAuth].
  final Usuario? usuario;
  /// Error de [ResultadoAuth].
  final String? error;
  /// Mensaje que se muestra al usuario.
  final String? mensaje;
}

/// Datos del formulario de registro (sin la contraseña).
class DatosRegistro {
  /// Crea [DatosRegistro] con los datos indicados.
  const DatosRegistro({
    required this.nombre,
    required this.edad,
    required this.correo,
    required this.rol,
    required this.consentimientoEn,
    required this.zonaHoraria,
    this.fechaNacimiento,
  });

  /// Nombre que se muestra.
  final String nombre;
  /// Edad en años.
  final int edad;
  /// Correo electrónico de [DatosRegistro].
  final Correo correo;
  /// Rol del usuario en la app.
  final RolUsuario rol;
  /// Fecha y hora: consentimiento en.
  final DateTime consentimientoEn;
  /// Zona horaria de [DatosRegistro].
  final String zonaHoraria;
  /// Fecha nacimiento de [DatosRegistro].
  final DateTime? fechaNacimiento;
}

/// Valores posibles de evento auth.
enum EventoAuth {
  /// Evento auth: sesión iniciada.
  sesionIniciada,
  /// Evento auth: sesión cerrada.
  sesionCerrada,
  /// Evento auth: recuperar contraseña.
  recuperarContrasena,
}

/// Puerta de la autenticación. Tiene dos implementaciones:
///  - AuthLocal: cuentas guardadas en el dispositivo (modo demostración / sin conexión).
///  - AuthSupabase: Supabase Authentication (registro, sesión, recuperación por correo).
abstract class AuthService {
  /// Indica si está remoto.
  bool get remoto;

  /// Eventos de [AuthService].
  Stream<EventoAuth> get eventos;

  /// La cuenta con sesión abierta al iniciar la app (null si no hay).
  Future<Usuario?> sesionGuardada();

  /// Inicia sesión (operación de [AuthService]).
  Future<ResultadoAuth> iniciarSesion(Correo correo, String contrasena);

  /// Registra (operación de [AuthService]).
  Future<ResultadoAuth> registrar(DatosRegistro datos, String contrasena);

  /// Cierra la sesión actual.
  Future<void> cerrarSesion();

  /// Envía el correo para recuperar la contraseña (solo Supabase).
  Future<String?> enviarRecuperacion(Correo correo);

  /// Pone una contraseña nueva. En Supabase requiere la sesión del enlace de recuperación.
  /// En local se identifica la cuenta por [correo].
  Future<String?> establecerContrasena(String nueva, {Correo? correo});

  /// Cambia contraseña (operación de [AuthService]).
  Future<String?> cambiarContrasena(Usuario usuario, String actual, String nueva);

  /// Cambia el correo de acceso (en Supabase envía un correo de confirmación).
  Future<String?> cambiarCorreo(Usuario usuario, Correo nuevo);

  /// Elimina cuenta (operación de [AuthService]).
  Future<String?> eliminarCuenta(Usuario usuario, String contrasena);
}

/// Largo mínimo contraseña.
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
