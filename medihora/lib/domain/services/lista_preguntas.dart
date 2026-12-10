import '../../core/fechas.dart';
import '../entities/cita_medica.dart';
import '../value_objects/pregunta_medico.dart';

/// Resultado de una operación sobre la lista: la lista nueva o un error.
class ResultadoPreguntas {
  /// Crea [ResultadoPreguntas] con los datos indicados.
  const ResultadoPreguntas(this.lista, [this.error]);

  /// Lista después de la operación (igual a la anterior si hubo error).
  final ListaPreguntas lista;

  /// Mensaje para el paciente si no se pudo hacer.
  final String? error;
}

/// Preguntas para el médico (nueva en la versión 2.7).
///
/// El paciente anota dudas en cuanto le surgen, las revisa en la consulta y
/// las marca como respondidas. Es inmutable: cada operación devuelve una lista nueva.
class ListaPreguntas {
  /// Crea [ListaPreguntas] con los datos indicados.
  const ListaPreguntas([this.todas = const <PreguntaMedico>[]]);

  /// Máximo de caracteres por pregunta.
  static const int maxCaracteres = 300;

  /// Máximo de preguntas pendientes a la vez.
  static const int maxPendientes = 30;

  /// Todas las preguntas, en el orden en que se guardaron.
  final List<PreguntaMedico> todas;

  /// Pendientes, de la más antigua a la más nueva (así se preguntan en orden).
  List<PreguntaMedico> get pendientes =>
      todas.where((p) => !p.respondida).toList()..sort((a, b) => a.creada.compareTo(b.creada));

  /// Respondidas, de la más reciente a la más antigua.
  List<PreguntaMedico> get respondidas =>
      todas.where((p) => p.respondida).toList()..sort((a, b) => b.respondidaEn!.compareTo(a.respondidaEn!));

  static String _clave(String t) => t.toLowerCase().replaceAll(RegExp(r'[^a-záéíóúüñ0-9]'), '');

  /// Agrega una pregunta nueva.
  ResultadoPreguntas agregar(String texto, DateTime ahora) {
    final t = texto.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty) return ResultadoPreguntas(this, 'Escribe tu pregunta.');
    if (t.length > maxCaracteres) {
      return ResultadoPreguntas(this, 'La pregunta es muy larga (máximo $maxCaracteres caracteres).');
    }
    if (pendientes.any((p) => _clave(p.texto) == _clave(t))) {
      return ResultadoPreguntas(this, 'Ya tienes anotada esa pregunta.');
    }
    if (pendientes.length >= maxPendientes) {
      return ResultadoPreguntas(this, 'Tienes $maxPendientes preguntas pendientes. Marca algunas como respondidas.');
    }
    final nueva = PreguntaMedico(id: 'p${ahora.microsecondsSinceEpoch}', texto: t, creada: ahora);
    return ResultadoPreguntas(ListaPreguntas([...todas, nueva]));
  }

  ListaPreguntas _cambiar(String id, PreguntaMedico Function(PreguntaMedico) f) =>
      ListaPreguntas([for (final p in todas) p.id == id ? f(p) : p]);

  /// Marca una pregunta como respondida, con la respuesta opcional del médico.
  ListaPreguntas responder(String id, String respuesta, DateTime ahora) =>
      _cambiar(id, (p) => p.conRespuesta(respuesta.trim(), ahora));

  /// Regresa una pregunta respondida a pendientes.
  ListaPreguntas reabrir(String id) => _cambiar(id, (p) => p.conRespuesta('', null));

  /// Quita una pregunta.
  ListaPreguntas eliminar(String id) => ListaPreguntas(todas.where((p) => p.id != id).toList());

  /// Texto para compartir o leer en la consulta.
  String textoCompartir({CitaMedica? cita}) {
    final b = StringBuffer('Preguntas para mi médico · MediHora\n');
    if (cita != null) {
      b.writeln('Cita: ${formatoFecha(cita.fecha)} a las ${formatoHora12(cita.fecha.hour, cita.fecha.minute)}'
          ' · ${cita.motivo}${(cita.profesional ?? '').trim().isEmpty ? '' : ' con ${cita.profesional}'}');
    }
    b.writeln();
    final p = pendientes;
    if (p.isEmpty) {
      b.writeln('No tengo preguntas pendientes.');
    } else {
      for (var i = 0; i < p.length; i++) {
        b.writeln('${i + 1}. ${p[i].texto}');
      }
    }
    return b.toString().trimRight();
  }

  /// Convierte a lista de mapas para guardarla.
  List<Map<String, Object?>> aLista() => [for (final p in todas) p.aMapa()];

  /// Lee una lista guardada; ignora las preguntas dañadas.
  static ListaPreguntas deLista(List<Object?> datos) {
    final lista = <PreguntaMedico>[];
    for (final d in datos) {
      if (d is! Map) continue;
      final p = PreguntaMedico.deMapa(Map<String, Object?>.from(d));
      if (p != null) lista.add(p);
    }
    return ListaPreguntas(lista);
  }
}
