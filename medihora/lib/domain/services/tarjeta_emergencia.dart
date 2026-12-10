import '../../core/fechas.dart';
import '../entities/medicamento.dart';
import '../value_objects/ficha_emergencia.dart';

/// Un dato de la tarjeta de emergencia: etiqueta y valor, por ejemplo «Alergias: Penicilina».
class DatoTarjeta {
  /// Crea [DatoTarjeta] con los datos indicados.
  const DatoTarjeta(this.etiqueta, this.valor);

  /// Etiqueta visible, por ejemplo «Tipo de sangre».
  final String etiqueta;

  /// Valor que se muestra.
  final String valor;
}

/// Tarjeta de emergencia lista para mostrar en pantalla y para codificar en un código QR.
class TarjetaEmergencia {
  /// Crea [TarjetaEmergencia] con los datos indicados.
  const TarjetaEmergencia({
    required this.nombre,
    required this.datos,
    required this.medicamentos,
    required this.textoQr,
    required this.medicamentosOmitidos,
    required this.faltantes,
  });

  /// Máximo de caracteres del texto del QR, para que cualquier cámara lo lea sin problemas.
  static const int maxTextoQr = 700;

  /// Nombre y edad del paciente, por ejemplo «María González, 68 años».
  final String nombre;

  /// Datos de emergencia que se muestran (solo los que el paciente escribió).
  final List<DatoTarjeta> datos;

  /// Medicamentos activos, uno por renglón: «Metformina 850 mg · Cada 12 horas».
  final List<String> medicamentos;

  /// Texto plano que se guarda en el código QR. Se lee sin internet y sin la app.
  final String textoQr;

  /// Cuántos medicamentos no cupieron en el QR (se indica con «+N más»).
  final int medicamentosOmitidos;

  /// Datos importantes que el paciente aún no ha escrito.
  final List<String> faltantes;

  /// Indica si la tarjeta tiene lo básico: tipo de sangre, alergias y contacto.
  bool get completa => faltantes.isEmpty;
}

/// Arma la tarjeta de emergencia con la ficha del paciente y sus medicamentos activos.
///
/// Solo reúne datos que el paciente ya registró; no agrega diagnósticos ni
/// recomendaciones. No incluye correo, contraseña ni identificadores internos.
///
/// ```dart
/// final tarjeta = GeneradorTarjetaEmergencia.generar(
///   nombrePaciente: 'María González',
///   edad: 68,
///   ficha: const FichaEmergencia(tipoSangre: 'O+', alergias: 'Penicilina'),
///   medicamentos: misMedicamentos,
///   ahora: DateTime.now(),
/// );
/// print(tarjeta.textoQr.startsWith('EMERGENCIA MÉDICA')); // true
/// ```
class GeneradorTarjetaEmergencia {
  const GeneradorTarjetaEmergencia._();

  /// Genera la tarjeta. Los medicamentos inactivos no se incluyen.
  static TarjetaEmergencia generar({
    required String nombrePaciente,
    required int edad,
    required FichaEmergencia ficha,
    required List<Medicamento> medicamentos,
    required DateTime ahora,
  }) {
    final nombre = edad > 0 ? '${nombrePaciente.trim()}, $edad años' : nombrePaciente.trim();

    final datos = <DatoTarjeta>[
      if (ficha.tipoSangre != null) DatoTarjeta('Tipo de sangre', ficha.tipoSangre!),
      if (ficha.alergias.trim().isNotEmpty) DatoTarjeta('Alergias', _limpiar(ficha.alergias)),
      if (ficha.padecimientos.trim().isNotEmpty) DatoTarjeta('Padecimientos', _limpiar(ficha.padecimientos)),
      if (ficha.contactoNombre.trim().isNotEmpty)
        DatoTarjeta(
          'Contacto de emergencia',
          [_limpiar(ficha.contactoNombre), if (ficha.telefonoNormalizado != null) _telefonoLegible(ficha.telefonoNormalizado!)]
              .join(' · '),
        ),
      if (ficha.notas.trim().isNotEmpty) DatoTarjeta('Notas', _limpiar(ficha.notas)),
    ];

    final activos = medicamentos.where((m) => m.activo).toList()
      ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    final lineasMed = ficha.incluirMedicamentos
        ? [for (final m in activos) '${m.nombre} ${m.dosis.texto} · ${m.horario.descripcionFrecuencia}']
        : <String>[];

    final encabezado = <String>[
      'EMERGENCIA MÉDICA · MediHora',
      'Nombre: $nombre',
      for (final d in datos) '${d.etiqueta}: ${d.valor}',
    ];
    final pie = 'Actualizado: ${formatoFecha(ficha.actualizada ?? ahora)}';

    // Agrega medicamentos mientras quepan; los que no caben se resumen como «+N más».
    var incluidos = lineasMed.length;
    String armar(int n) {
      final meds = lineasMed.take(n).toList();
      final omitidos = lineasMed.length - n;
      return [
        ...encabezado,
        if (lineasMed.isNotEmpty) 'Medicamentos:',
        for (final l in meds) '- $l',
        if (omitidos > 0) '- +$omitidos más (ver la app)',
        pie,
      ].join('\n');
    }

    var texto = armar(incluidos);
    while (texto.length > TarjetaEmergencia.maxTextoQr && incluidos > 0) {
      incluidos--;
      texto = armar(incluidos);
    }
    if (texto.length > TarjetaEmergencia.maxTextoQr) {
      texto = texto.substring(0, TarjetaEmergencia.maxTextoQr);
    }

    return TarjetaEmergencia(
      nombre: nombre,
      datos: datos,
      medicamentos: lineasMed,
      textoQr: texto,
      medicamentosOmitidos: lineasMed.length - incluidos,
      faltantes: ficha.faltantes,
    );
  }

  static String _limpiar(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String _telefonoLegible(String d) => '${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}';
}
