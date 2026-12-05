/// Un registro de agua: cuánta se tomó y a qué hora.
/// [conMedicina] marca los vasos que se tomaron junto con una medicina.
class ConsumoAgua {
  /// Crea [ConsumoAgua] con los datos indicados.
  const ConsumoAgua({
    required this.id,
    required this.usuarioId,
    required this.fechaHora,
    required this.mililitros,
    this.conMedicina = false,
  });

  /// Identificador único de [ConsumoAgua].
  final String id;
  /// Identificador de usuario.
  final String usuarioId;
  /// Fecha y hora.
  final DateTime fechaHora;
  /// Número de mililitros.
  final int mililitros;
  /// Indica si con medicina.
  final bool conMedicina;
}
