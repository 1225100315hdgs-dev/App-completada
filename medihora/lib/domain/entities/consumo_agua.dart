/// Un registro de agua: cuánta se tomó y a qué hora.
/// [conMedicina] marca los vasos que se tomaron junto con una medicina.
class ConsumoAgua {
  const ConsumoAgua({
    required this.id,
    required this.usuarioId,
    required this.fechaHora,
    required this.mililitros,
    this.conMedicina = false,
  });

  final String id;
  final String usuarioId;
  final DateTime fechaHora;
  final int mililitros;
  final bool conMedicina;
}
