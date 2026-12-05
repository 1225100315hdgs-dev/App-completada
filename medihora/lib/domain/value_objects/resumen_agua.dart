/// Meta diaria de agua que se usa si la persona no eligió otra.
const int metaAguaPorDefectoMl = 2000;

/// Un vaso estándar.
const int vasoMl = 250;

/// Meta minima ml.
const int metaMinimaMl = 500;
/// Meta maxima ml.
const int metaMaximaMl = 5000;

/// Vista calculada: cuánta agua se tomó en un día frente a la meta.
class ResumenAgua {
  /// Crea [ResumenAgua] con los datos indicados.
  const ResumenAgua({
    required this.fecha,
    required this.consumidoMl,
    required this.metaMl,
  });

  /// Fecha del registro.
  final DateTime fecha;
  /// Consumido ml de [ResumenAgua].
  final int consumidoMl;
  /// Meta ml de [ResumenAgua].
  final int metaMl;

  /// De 0.0 a 1.0 (no pasa de 1 aunque se rebase la meta).
  double get progreso =>
      metaMl <= 0 ? 0.0 : (consumidoMl / metaMl).clamp(0.0, 1.0).toDouble();

  /// Porcentaje de [ResumenAgua].
  int get porcentaje => (progreso * 100).round();

  /// Indica si está cumplida.
  bool get cumplida => metaMl > 0 && consumidoMl >= metaMl;

  /// Faltante ml de [ResumenAgua].
  int get faltanteMl => cumplida ? 0 : metaMl - consumidoMl;

  /// Cuántos vasos faltan, redondeado hacia arriba.
  int get vasosFaltantes => (faltanteMl / vasoMl).ceil();
}
