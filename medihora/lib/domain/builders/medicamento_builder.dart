import '../../core/ids.dart';
import '../entities/medicamento.dart';
import '../value_objects/dosis.dart';
import '../value_objects/estados.dart';
import '../value_objects/horario.dart';

/// Error: datos inválidos.
class DatosInvalidosException implements Exception {
  /// Crea [DatosInvalidosException] con los datos indicados.
  DatosInvalidosException(this.errores);

  /// Errores de [DatosInvalidosException].
  final List<String> errores;

  @override
  String toString() => 'DatosInvalidosException: ${errores.join(' | ')}';
}

/// Patrón Builder: arma un Medicamento paso a paso.
/// Obligatorios: usuario, nombre, dosis y horario. Opcionales: indicación e información adicional.
class MedicamentoBuilder {
  String? _id;
  String? _usuarioId;
  String? _nombre;
  Dosis? _dosis;
  Horario? _horario;
  IndicacionAlimento? _indicacion;
  String? _informacion;
  DateTime? _fechaAlta;
  DateTime? _fechaInicio;
  int? _duracionDias;
  bool _activo = true;
  List<Horario> _adicionales = const <Horario>[];
  double? _existencias;

  /// Asigna horarios adicionales y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conHorariosAdicionales(List<Horario> horarios) {
    _adicionales = horarios;
    return this;
  }

  /// Asigna existencias y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conExistencias(double? existencias) {
    _existencias = existencias;
    return this;
  }

  /// Asigna activo y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conActivo(bool activo) {
    _activo = activo;
    return this;
  }

  /// Asigna id y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conId(String id) {
    _id = id;
    return this;
  }

  /// Asigna usuario y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conUsuario(String usuarioId) {
    _usuarioId = usuarioId;
    return this;
  }

  String? _catalogoId;
  String? _creadoPorId;

  /// Medicamento del catálogo del administrador (opcional).
  MedicamentoBuilder conCatalogo(String? catalogoId) {
    _catalogoId = catalogoId;
    return this;
  }

  /// Asigna creado por y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conCreadoPor(String? usuarioId) {
    _creadoPorId = usuarioId;
    return this;
  }

  /// Asigna nombre y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conNombre(String nombre) {
    _nombre = nombre;
    return this;
  }

  /// Asigna dosis y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conDosis(Dosis? dosis) {
    _dosis = dosis;
    return this;
  }

  /// Asigna horario y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conHorario(Horario? horario) {
    _horario = horario;
    return this;
  }

  /// Asigna indicación alimento y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conIndicacionAlimento(IndicacionAlimento? indicacion) {
    _indicacion = indicacion;
    return this;
  }

  /// Asigna información adicional y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conInformacionAdicional(String? informacion) {
    _informacion = informacion;
    return this;
  }

  /// Asigna fecha alta y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conFechaAlta(DateTime fechaAlta) {
    _fechaAlta = fechaAlta;
    return this;
  }

  /// Asigna fecha inicio y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conFechaInicio(DateTime fechaInicio) {
    _fechaInicio = fechaInicio;
    return this;
  }

  /// Asigna duración días y devuelve el mismo builder para seguir encadenando.
  MedicamentoBuilder conDuracionDias(int? duracionDias) {
    _duracionDias = duracionDias;
    return this;
  }

  /// Valida los datos y devuelve el mensaje de error, o `null` si son correctos.
  List<String> validar() {
    final errores = <String>[];
    if (_usuarioId == null || _usuarioId!.isEmpty) {
      errores.add('Falta la persona usuaria.');
    }
    if (_nombre == null || _nombre!.trim().isEmpty) {
      errores.add('Escribe el nombre del medicamento.');
    }
    if (_dosis == null) {
      errores.add('Escribe la dosis, por ejemplo: 1 tableta.');
    }
    if (_horario == null) {
      errores.add('Elige la hora de la toma.');
    } else if (!Horario.intervalosDisponibles
        .contains(_horario!.intervaloHoras)) {
      errores.add('Elige un intervalo de toma disponible.');
    }
    if (_existencias != null && _existencias! < 0) {
      errores.add('Las existencias no pueden ser negativas.');
    }
    if (_duracionDias != null && (_duracionDias! < 1 || _duracionDias! > 365)) {
      errores.add('La duración debe ser de 1 a 365 días.');
    }
    return errores;
  }

  /// Construye (operación de [MedicamentoBuilder]).
  Medicamento construir() {
    final errores = validar();
    if (errores.isNotEmpty) throw DatosInvalidosException(errores);

    final info = _informacion?.trim();
    final fechaAlta = _fechaAlta ?? DateTime.now();
    return Medicamento(
      id: _id ?? generarId(),
      usuarioId: _usuarioId!,
      nombre: _nombre!.trim(),
      dosis: _dosis!,
      horario: _horario!,
      fechaInicio: _fechaInicio ?? fechaAlta,
      duracionDias: _duracionDias,
      indicacionAlimento: _indicacion,
      informacionAdicional: (info == null || info.isEmpty) ? null : info,
      fechaAlta: fechaAlta,
      activo: _activo,
      horariosAdicionales: _adicionales,
      existencias: _existencias,
      catalogoId: _catalogoId,
      creadoPorId: _creadoPorId,
    );
  }
}
