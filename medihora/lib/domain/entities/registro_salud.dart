/// Lo que la persona anota en su diario de salud. Solo lo ven ella y sus
/// profesionales vinculados. MediHora no interpreta los valores ni da consejos médicos.
enum TipoRegistroSalud {
  sintoma,
  efectoSecundario,
  presion,
  glucosa,
  peso,
  temperatura,
  frecuenciaCardiaca,
}

extension TipoRegistroSaludX on TipoRegistroSalud {
  String get etiqueta {
    switch (this) {
      case TipoRegistroSalud.sintoma:
        return 'Síntoma';
      case TipoRegistroSalud.efectoSecundario:
        return 'Efecto secundario';
      case TipoRegistroSalud.presion:
        return 'Presión arterial';
      case TipoRegistroSalud.glucosa:
        return 'Glucosa';
      case TipoRegistroSalud.peso:
        return 'Peso';
      case TipoRegistroSalud.temperatura:
        return 'Temperatura';
      case TipoRegistroSalud.frecuenciaCardiaca:
        return 'Pulso';
    }
  }

  /// true para las que llevan un número (y aparecen en la gráfica).
  bool get esMedicion => this != TipoRegistroSalud.sintoma && this != TipoRegistroSalud.efectoSecundario;

  String get unidad {
    switch (this) {
      case TipoRegistroSalud.presion:
        return 'mmHg';
      case TipoRegistroSalud.glucosa:
        return 'mg/dL';
      case TipoRegistroSalud.peso:
        return 'kg';
      case TipoRegistroSalud.temperatura:
        return '°C';
      case TipoRegistroSalud.frecuenciaCardiaca:
        return 'lpm';
      case TipoRegistroSalud.sintoma:
      case TipoRegistroSalud.efectoSecundario:
        return '';
    }
  }

  /// Nombre en la columna `health_records.kind` de Supabase.
  String get clave {
    switch (this) {
      case TipoRegistroSalud.sintoma:
        return 'sintoma';
      case TipoRegistroSalud.efectoSecundario:
        return 'efecto_secundario';
      case TipoRegistroSalud.presion:
        return 'presion';
      case TipoRegistroSalud.glucosa:
        return 'glucosa';
      case TipoRegistroSalud.peso:
        return 'peso';
      case TipoRegistroSalud.temperatura:
        return 'temperatura';
      case TipoRegistroSalud.frecuenciaCardiaca:
        return 'pulso';
    }
  }

  static TipoRegistroSalud deClave(String? clave) {
    for (final t in TipoRegistroSalud.values) {
      if (t.clave == clave || t.name == clave) return t;
    }
    return TipoRegistroSalud.sintoma;
  }

  /// Rango aceptado para que no se guarden errores de dedo (no es un rango "normal").
  (double, double) get rango {
    switch (this) {
      case TipoRegistroSalud.presion:
        return (40, 300);
      case TipoRegistroSalud.glucosa:
        return (10, 800);
      case TipoRegistroSalud.peso:
        return (1, 400);
      case TipoRegistroSalud.temperatura:
        return (30, 45);
      case TipoRegistroSalud.frecuenciaCardiaca:
        return (20, 250);
      case TipoRegistroSalud.sintoma:
      case TipoRegistroSalud.efectoSecundario:
        return (0, 0);
    }
  }
}

class RegistroSalud {
  const RegistroSalud({
    required this.id,
    required this.pacienteId,
    required this.fecha,
    required this.tipo,
    this.valor,
    this.valor2,
    this.descripcion,
    this.intensidad,
    this.medicamentoId,
  });

  final String id;
  final String pacienteId;
  final DateTime fecha;
  final TipoRegistroSalud tipo;

  /// Medición principal (en presión: la sistólica).
  final double? valor;

  /// Solo presión: la diastólica.
  final double? valor2;

  /// Qué sintió (síntomas y efectos secundarios) o una nota.
  final String? descripcion;

  /// 1 (leve) a 5 (muy fuerte), para síntomas y efectos secundarios.
  final int? intensidad;

  /// Medicamento al que la persona relaciona el efecto (opcional).
  final String? medicamentoId;

  String get valorTexto {
    String n(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
    if (!tipo.esMedicion) return descripcion ?? '';
    if (valor == null) return '-';
    if (tipo == TipoRegistroSalud.presion) return '${n(valor!)}/${valor2 == null ? '-' : n(valor2!)} ${tipo.unidad}';
    return '${n(valor!)} ${tipo.unidad}';
  }

  /// Devuelve el mensaje de error o null.
  String? validar() {
    if (tipo.esMedicion) {
      final v = valor;
      final (min, max) = tipo.rango;
      if (v == null) return 'Escribe el valor de ${tipo.etiqueta.toLowerCase()}.';
      if (v < min || v > max) return 'Revisa el valor: debe estar entre ${min.toInt()} y ${max.toInt()} ${tipo.unidad}.';
      if (tipo == TipoRegistroSalud.presion) {
        final d = valor2;
        if (d == null) return 'Escribe los dos números de la presión (por ejemplo 120/80).';
        if (d < 20 || d > 200 || d >= v) return 'Revisa la presión: el segundo número debe ser menor que el primero.';
      }
    } else {
      final d = (descripcion ?? '').trim();
      if (d.length < 2) return 'Describe lo que sentiste.';
      if (d.length > 300) return 'La descripción es demasiado larga (máximo 300).';
      final i = intensidad;
      if (i == null || i < 1 || i > 5) return 'Elige qué tan fuerte fue (1 a 5).';
    }
    return null;
  }
}
