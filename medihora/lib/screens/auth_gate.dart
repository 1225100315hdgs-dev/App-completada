import 'package:flutter/material.dart';

import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import 'login_screen.dart';
import 'nueva_contrasena_screen.dart';
import 'shells.dart';

/// Decide qué mostrar: el acceso si no hay sesión, la pantalla de contraseña nueva
/// si se abrió el enlace de recuperación, o la navegación de cada tipo de usuario.
/// Se actualiza sola cuando alguien entra o cierra sesión (Observer).
class AuthGate extends StatelessWidget {
  /// Crea [AuthGate] con los datos indicados.
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (app.recuperandoContrasena) return const NuevaContrasenaScreen();
    final usuario = app.usuario;
    if (usuario == null) return const LoginScreen();
    switch (usuario.rol) {
      case RolUsuario.paciente:
        return const PacienteShell();
      case RolUsuario.cuidador:
        return const CuidadorShell();
      case RolUsuario.profesional:
        return const ProfesionalShell();
      case RolUsuario.admin:
        return const AdminShell();
    }
  }
}
