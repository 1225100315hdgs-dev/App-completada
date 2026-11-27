/// Números del dashboard del administrador (vista calculada, no es una entidad).
class ResumenAdmin {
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

  final int usuarios;
  final int pacientes;
  final int cuidadores;
  final int administradores;
  final int medicinas;
  final int tomasOmitidas;
  final int alertasSinAtender;
  final int profesionales;

  /// Tomas ya vencidas o confirmadas (base del cumplimiento global).
  final int tomasProgramadas;
  final int tomasTomadas;
  final int catalogo;
  final int usuariosInactivos;

  /// Cumplimiento global en porcentaje (0 a 100).
  double get cumplimiento => tomasProgramadas == 0 ? 0 : tomasTomadas * 100 / tomasProgramadas;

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
