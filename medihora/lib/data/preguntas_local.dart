import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/services/lista_preguntas.dart';

/// Guarda las preguntas para el médico solo en este teléfono.
class PreguntasLocal {
  /// Crea [PreguntasLocal] con los datos indicados.
  const PreguntasLocal();

  static String _clave(String usuarioId) => 'medihora_preguntas_$usuarioId';

  /// Lee las preguntas del usuario (lista vacía si no hay o están dañadas).
  Future<ListaPreguntas> leer(String usuarioId) async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_clave(usuarioId));
    if (texto == null) return const ListaPreguntas();
    try {
      return ListaPreguntas.deLista(jsonDecode(texto) as List<Object?>);
    } catch (_) {
      return const ListaPreguntas();
    }
  }

  /// Guarda las preguntas del usuario.
  Future<void> guardar(String usuarioId, ListaPreguntas lista) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clave(usuarioId), jsonEncode(lista.aLista()));
  }
}
