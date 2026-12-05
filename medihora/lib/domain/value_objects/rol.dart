/// Los 4 tipos de usuario de MediHora; cada uno tiene su propio panel.
/// El rol es global (de la cuenta). La relación concreta con un paciente
/// (cuidador o profesional) se define con un vínculo autorizado por el paciente.
enum RolUsuario {
  /// Rol usuario: paciente.
  paciente,
  /// Rol usuario: cuidador.
  cuidador,
  /// Rol usuario: profesional.
  profesional,
  /// Rol usuario: admin.
  admin,
}

/// Funciones auxiliares de [RolUsuario].
extension RolUsuarioX on RolUsuario {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case RolUsuario.paciente:
        return 'Paciente';
      case RolUsuario.cuidador:
        return 'Familiar o cuidador';
      case RolUsuario.profesional:
        return 'Profesional de salud';
      case RolUsuario.admin:
        return 'Administrador';
    }
  }

  /// Descripción de este valor para mostrar al usuario.
  String get descripcion {
    switch (this) {
      case RolUsuario.paciente:
        return 'Recibo recordatorios y llevo mi tratamiento';
      case RolUsuario.cuidador:
        return 'Acompaño a un familiar y recibo sus alertas';
      case RolUsuario.profesional:
        return 'Doy seguimiento a pacientes que me autorizan';
      case RolUsuario.admin:
        return 'Administro cuentas, catálogos y la operación';
    }
  }

  /// Roles que una persona puede elegir al registrarse.
  /// El administrador solo se asigna desde el panel de administración.
  static const List<RolUsuario> registrables = [
    RolUsuario.paciente,
    RolUsuario.cuidador,
    RolUsuario.profesional,
  ];
}
