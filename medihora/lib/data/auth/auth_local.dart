import 'dart:async';

import '../../core/ids.dart';
import '../../core/seguridad.dart';
import '../../domain/entities/usuario.dart';
import '../../domain/repositories/medihora_repository.dart';
import '../../domain/services/auth_service.dart';
import '../../domain/value_objects/correo.dart';
import '../../domain/value_objects/rol.dart';

/// Cuentas guardadas en el dispositivo (contraseña con hash, nunca en claro).
/// Es el modo de demostración y el respaldo cuando no hay Supabase configurado.
class AuthLocal implements AuthService {
  /// Crea [AuthLocal] con los datos indicados.
  AuthLocal(this.repo);

  /// Repositorio de datos que se usa.
  final MediHoraRepository repo;
  final StreamController<EventoAuth> _eventos = StreamController<EventoAuth>.broadcast();

  @override
  bool get remoto => false;

  @override
  Stream<EventoAuth> get eventos => _eventos.stream;

  @override
  Future<Usuario?> sesionGuardada() async {
    final u = repo.usuarioEnSesion();
    return (u != null && u.activo) ? u : null;
  }

  @override
  Future<ResultadoAuth> iniciarSesion(Correo correo, String contrasena) async {
    final u = repo.usuarioPorCorreo(correo);
    if (u == null || u.contrasenaHash != hashContrasena(contrasena)) {
      return const ResultadoAuth.error('Correo o contraseña incorrectos.');
    }
    if (!u.activo) {
      return const ResultadoAuth.error('Tu cuenta está desactivada. Habla con el administrador.');
    }
    await repo.abrirSesion(u.id);
    _eventos.add(EventoAuth.sesionIniciada);
    return ResultadoAuth.ok(u);
  }

  @override
  Future<ResultadoAuth> registrar(DatosRegistro d, String contrasena) async {
    if (repo.usuarioPorCorreo(d.correo) != null) {
      return const ResultadoAuth.error('Ese correo ya está registrado.');
    }
    final rol = d.rol == RolUsuario.admin ? RolUsuario.paciente : d.rol;
    final u = Usuario(
      id: generarId(),
      nombre: d.nombre,
      edad: d.edad,
      correo: d.correo,
      contrasenaHash: hashContrasena(contrasena),
      rol: rol,
      consentimientoEn: d.consentimientoEn,
      fechaNacimiento: d.fechaNacimiento,
      zonaHoraria: d.zonaHoraria,
    );
    await repo.guardarUsuario(u);
    await repo.abrirSesion(u.id);
    _eventos.add(EventoAuth.sesionIniciada);
    return ResultadoAuth.ok(u);
  }

  @override
  Future<void> cerrarSesion() async {
    await repo.cerrarSesion();
    _eventos.add(EventoAuth.sesionCerrada);
  }

  @override
  Future<String?> enviarRecuperacion(Correo correo) async =>
      'La recuperación por correo solo está disponible con Supabase.';

  @override
  Future<String?> establecerContrasena(String nueva, {Correo? correo}) async {
    final u = correo == null ? repo.usuarioEnSesion() : repo.usuarioPorCorreo(correo);
    if (u == null) return 'No encontramos esa cuenta.';
    final error = validarContrasenaNueva(nueva);
    if (error != null) return error;
    await repo.guardarUsuario(u.copiarCon(contrasenaHash: hashContrasena(nueva)));
    return null;
  }

  @override
  Future<String?> cambiarContrasena(Usuario usuario, String actual, String nueva) async {
    final u = repo.usuarioPorId(usuario.id) ?? usuario;
    if (u.contrasenaHash != hashContrasena(actual)) {
      return 'La contraseña actual no es correcta.';
    }
    final error = validarContrasenaNueva(nueva);
    if (error != null) return error;
    await repo.guardarUsuario(u.copiarCon(contrasenaHash: hashContrasena(nueva)));
    return null;
  }

  @override
  Future<String?> cambiarCorreo(Usuario usuario, Correo nuevo) async {
    final otro = repo.usuarioPorCorreo(nuevo);
    if (otro != null && otro.id != usuario.id) return 'Ese correo ya está registrado.';
    return null;
  }

  @override
  Future<String?> eliminarCuenta(Usuario usuario, String contrasena) async {
    final u = repo.usuarioPorId(usuario.id) ?? usuario;
    if (u.contrasenaHash != hashContrasena(contrasena)) {
      return 'La contraseña no es correcta.';
    }
    await repo.eliminarUsuario(u.id);
    _eventos.add(EventoAuth.sesionCerrada);
    return null;
  }
}
