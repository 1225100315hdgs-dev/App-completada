import '../value_objects/contacto.dart';
import '../value_objects/parentesco.dart';

/// Qué información decide compartir el paciente con cada cuidador.
enum PermisoCuidador {
  alertasDosis,
  dosisRegistradas,
  objetivoDiario,
  revisionTratamiento,
  incidencias,

  /// Puede marcar como tomada una dosis en nombre del paciente.
  registrarTomas,
}

extension PermisoCuidadorX on PermisoCuidador {
  String get etiqueta {
    switch (this) {
      case PermisoCuidador.alertasDosis:
        return 'Dosis pendientes o sin confirmar';
      case PermisoCuidador.dosisRegistradas:
        return 'Cada dosis registrada';
      case PermisoCuidador.objetivoDiario:
        return 'Cuando completo mis tomas del día';
      case PermisoCuidador.revisionTratamiento:
        return 'Tratamientos por revisar o terminar';
      case PermisoCuidador.incidencias:
        return 'Incidencias que reporte';
      case PermisoCuidador.registrarTomas:
        return 'Puede registrar mis dosis por mí';
    }
  }

  /// Nombre en la columna `caregivers.permissions` de Supabase.
  String get clave {
    switch (this) {
      case PermisoCuidador.alertasDosis:
        return 'alertas_dosis';
      case PermisoCuidador.dosisRegistradas:
        return 'dosis_registradas';
      case PermisoCuidador.objetivoDiario:
        return 'objetivo_diario';
      case PermisoCuidador.revisionTratamiento:
        return 'revision_tratamiento';
      case PermisoCuidador.incidencias:
        return 'incidencias';
      case PermisoCuidador.registrarTomas:
        return 'registrar_tomas';
    }
  }

  static PermisoCuidador? deClave(String clave) {
    if (clave == 'recibir_alertas') return PermisoCuidador.alertasDosis;
    for (final p in PermisoCuidador.values) {
      if (p.clave == clave) return p;
    }
    return null;
  }
}

const Set<PermisoCuidador> permisosCuidadorPorDefecto = {
  PermisoCuidador.alertasDosis,
  PermisoCuidador.revisionTratamiento,
  PermisoCuidador.incidencias,
};

/// Contacto de confianza. No tiene cuenta propia en la app.
class Cuidador {
  const Cuidador({
    required this.id,
    required this.usuarioId,
    required this.nombre,
    required this.parentesco,
    required this.contacto,
    this.consentimiento = true,
    this.verificado = true,
    this.permisos = permisosCuidadorPorDefecto,
  });

  final String id;
  final String usuarioId;
  final String nombre;
  final Parentesco parentesco;
  final Contacto contacto;

  /// La persona autorizó que se comparta información de sus tomas con este cuidador.
  final bool consentimiento;

  /// El contacto se comprobó con un código. Solo a un cuidador verificado y con
  /// consentimiento se le envían avisos.
  final bool verificado;

  /// Información que el paciente autorizó compartir.
  final Set<PermisoCuidador> permisos;

  bool get puedeRecibirAvisos =>
      consentimiento && verificado && permisos.contains(PermisoCuidador.alertasDosis);

  bool comparte(PermisoCuidador permiso) => consentimiento && permisos.contains(permiso);

  Cuidador conPermisos(Set<PermisoCuidador> nuevos) => Cuidador(
        id: id,
        usuarioId: usuarioId,
        nombre: nombre,
        parentesco: parentesco,
        contacto: contacto,
        consentimiento: consentimiento,
        verificado: verificado,
        permisos: nuevos,
      );
}
