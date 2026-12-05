import 'medicamento.dart';
import 'toma.dart';

/// Una toma junto con su medicamento (lo que necesitan las pantallas).
class TomaDetalle {
  /// Crea [TomaDetalle] con los datos indicados.
  const TomaDetalle(this.toma, this.medicamento);

  /// Toma relacionada de [TomaDetalle].
  final Toma toma;
  /// Medicamento relacionado de [TomaDetalle].
  final Medicamento medicamento;
}
