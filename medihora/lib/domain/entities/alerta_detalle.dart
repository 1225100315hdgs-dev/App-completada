import 'alerta_cuidador.dart';
import 'cuidador.dart';
import 'medicamento.dart';
import 'toma.dart';
import 'usuario.dart';

/// Una alerta junto con todo lo que las pantallas necesitan mostrar:
/// la toma omitida, su medicina, la persona (paciente) y el cuidador avisado.
class AlertaDetalle {
  /// Crea [AlertaDetalle] con los datos indicados.
  const AlertaDetalle({
    required this.alerta,
    required this.toma,
    required this.medicamento,
    required this.paciente,
    required this.cuidador,
  });

  /// Alerta de [AlertaDetalle].
  final AlertaCuidador alerta;
  /// Toma relacionada de [AlertaDetalle].
  final Toma toma;
  /// Medicamento relacionado de [AlertaDetalle].
  final Medicamento medicamento;
  /// Paciente relacionado de [AlertaDetalle].
  final Usuario paciente;
  /// Cuidador relacionado de [AlertaDetalle].
  final Cuidador cuidador;
}
