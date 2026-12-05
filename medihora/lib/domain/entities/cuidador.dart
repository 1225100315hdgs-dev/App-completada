import '../value_objects/contacto.dart';
import '../value_objects/parentesco.dart';

/// Qué información decide compartir el paciente con cada cuidador.
enum PermisoCuidador {
  /// Permiso cuidador: alertas dosis.
  alertasDosis,
  /// Permiso cuidador: dosis registradas.
  dosisRegistradas,
  /// Permiso cuidador: objetivo diario.
  objetivoDiario,
  /// Permiso cuidador: revisión tratamiento.
  revisionTratamiento,
  /// Permiso cuidador: incidencias.
  incidencias,

  /// Puede marcar como tomada una dosis en nombre del paciente.
  registrarTomas,
}

/// Funciones auxiliares de [PermisoCuidador].
extension PermisoCuidadorX on PermisoCuidador {
  /// Texto que se muestra para este valor.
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

  /// Obtiene el valor a partir de su clave guardada; usa el predeterminado si no existe.
  static PermisoCuidador? deClave(String clave) {
    if (clave == 'recibir_alertas') return PermisoCuidador.alertasDosis;
    for (final p in PermisoCuidador.values) {
      if (p.clave == clave) return p;
    }
    return null;
  }
}

/// Permisos cuidador por defecto.
const Set<PermisoCuidador> permisosCuidadorPorDefecto = {
  PermisoCuidador.alertasDosis,
  PermisoCuidador.revisionTratamiento,
  PermisoCuidador.incidencias,
};

/// Contacto de confianza. No tiene cuenta propia en la app.
class Cuidador {
  /// Crea [Cuidador] con los datos indicados.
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

  /// Identificador único de [Cuidador].
  final String id;
  /// Identificador de usuario.
  final String usuarioId;
  /// Nombre que se muestra.
  final String nombre;
  /// Parentesco de [Cuidador].
  final Parentesco parentesco;
  /// Contacto de [Cuidador].
  final Contacto contacto;

  /// La persona autorizó que se comparta información de sus tomas con este cuidador.
  final bool consentimiento;

  /// El contacto se comprobó con un código. Solo a un cuidador verificado y con
  /// consentimiento se le envían avisos.
  final bool verificado;

  /// Información que el paciente autorizó compartir.
  final Set<PermisoCuidador> permisos;

  /// Indica si puede recibir avisos.
  bool get puedeRecibirAvisos =>
      consentimiento && verificado && permisos.contains(PermisoCuidador.alertasDosis);

  /// Devuelve comparte (operación de [Cuidador]).
  bool comparte(PermisoCuidador permiso) => consentimiento && permisos.contains(permiso);

  /// Asigna permisos y devuelve el mismo builder para seguir encadenando.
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
