import '../value_objects/correo.dart';
import '../value_objects/rol.dart';

/// Usuario.
class Usuario {
  /// Crea [Usuario] con los datos indicados.
  const Usuario({
    required this.id,
    required this.nombre,
    required this.edad,
    required this.correo,
    required this.contrasenaHash,
    this.rol = RolUsuario.paciente,
    this.activo = true,
    this.consentimientoEn,
    this.fechaNacimiento,
    this.zonaHoraria,
    this.telefono,
  });

  /// Identificador único de [Usuario].
  final String id;
  /// Nombre que se muestra.
  final String nombre;
  /// Edad en años.
  final int edad;
  /// Correo electrónico de [Usuario].
  final Correo correo;
  /// Contraseña hash de [Usuario].
  final String contrasenaHash;
  /// Rol del usuario en la app.
  final RolUsuario rol;

  /// Una cuenta desactivada por el administrador no puede iniciar sesión.
  final bool activo;

  /// Cuándo aceptó el tratamiento de sus datos personales y de salud
  /// (null en cuentas de ejemplo anteriores al consentimiento).
  final DateTime? consentimientoEn;

  /// Si se conoce, la edad se calcula con ella y nunca queda desactualizada.
  final DateTime? fechaNacimiento;

  /// Zona horaria con la que se programan las tomas, por ejemplo "UTC-06:00".
  final String? zonaHoraria;

  /// Teléfono para que sus cuidadores puedan llamarle o escribirle (opcional).
  final String? telefono;

  /// Edad a la fecha [hoy]: calculada si hay fecha de nacimiento; si no, la guardada.
  int edadEn(DateTime hoy) {
    final n = fechaNacimiento;
    if (n == null) return edad;
    var e = hoy.year - n.year;
    if (hoy.month < n.month || (hoy.month == n.month && hoy.day < n.day)) e--;
    return e;
  }

  /// Devuelve una copia con los campos indicados cambiados.
  Usuario copiarCon({
    String? nombre,
    int? edad,
    Correo? correo,
    String? contrasenaHash,
    RolUsuario? rol,
    bool? activo,
    DateTime? fechaNacimiento,
    String? zonaHoraria,
    String? telefono,
  }) {
    return Usuario(
      id: id,
      nombre: nombre ?? this.nombre,
      edad: edad ?? this.edad,
      correo: correo ?? this.correo,
      contrasenaHash: contrasenaHash ?? this.contrasenaHash,
      rol: rol ?? this.rol,
      activo: activo ?? this.activo,
      consentimientoEn: consentimientoEn,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      zonaHoraria: zonaHoraria ?? this.zonaHoraria,
      telefono: telefono ?? this.telefono,
    );
  }
}
