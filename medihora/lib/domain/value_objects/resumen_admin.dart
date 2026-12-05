/// Números del dashboard del administrador (vista calculada, no es una entidad).
class ResumenAdmin {
  /// Crea [ResumenAdmin] con los datos indicados.
  const ResumenAdmin({
    required this.usuarios,
    required this.pacientes,
    required this.cuidadores,
    required this.administradores,
    required this.medicinas,
    required this.tomasOmitidas,
    required this.alertasSinAtender,
    this.profesionales = 0,
    this.tomasProgramadas = 0,
    this.tomasTomadas = 0,
    this.catalogo = 0,
    this.usuariosInactivos = 0,
  });

  /// Número de usuarios.
  final int usuarios;
  /// Número de pacientes.
  final int pacientes;
  /// Cuidadores incluidos de [ResumenAdmin].
  final int cuidadores;
  /// Número de administradores.
  final int administradores;
  /// Número de medicinas.
  final int medicinas;
  /// Número de tomas omitidas.
  final int tomasOmitidas;
  /// Alertas sin atender.
  final int alertasSinAtender;
  /// Número de profesionales.
  final int profesionales;

  /// Tomas ya vencidas o confirmadas (base del cumplimiento global).
  final int tomasProgramadas;
  /// Número de tomas tomadas.
  final int tomasTomadas;
  /// Catálogo de [ResumenAdmin].
  final int catalogo;
  /// Número de usuarios inactivos.
  final int usuariosInactivos;

  /// Cumplimiento global en porcentaje (0 a 100).
  double get cumplimiento => tomasProgramadas == 0 ? 0 : tomasTomadas * 100 / tomasProgramadas;

  /// Vacío de [ResumenAdmin].
  static const ResumenAdmin vacio = ResumenAdmin(
    usuarios: 0,
    pacientes: 0,
    cuidadores: 0,
    administradores: 0,
    medicinas: 0,
    tomasOmitidas: 0,
    alertasSinAtender: 0,
  );
}
