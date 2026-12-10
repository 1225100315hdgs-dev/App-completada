import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/value_objects/ficha_emergencia.dart';

/// Guarda la ficha de emergencia solo en este teléfono (no se sube al servidor).
///
/// Así los datos sensibles (alergias, padecimientos, tipo de sangre) quedan bajo
/// control del paciente: solo salen del teléfono si él comparte la tarjeta.
class FichaEmergenciaLocal {
  /// Crea [FichaEmergenciaLocal] con los datos indicados.
  const FichaEmergenciaLocal();

  static String _clave(String usuarioId) => 'medihora_ficha_emergencia_$usuarioId';

  /// Lee la ficha del usuario; devuelve una ficha vacía si no hay o si está dañada.
  Future<FichaEmergencia> leer(String usuarioId) async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_clave(usuarioId));
    if (texto == null) return FichaEmergencia.vacia;
    try {
      return FichaEmergencia.deMapa(Map<String, Object?>.from(jsonDecode(texto) as Map));
    } catch (_) {
      return FichaEmergencia.vacia;
    }
  }

  /// Guarda la ficha del usuario en el teléfono.
  Future<void> guardar(String usuarioId, FichaEmergencia ficha) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clave(usuarioId), jsonEncode(ficha.aMapa()));
  }

  /// Borra la ficha del usuario de este teléfono.
  Future<void> borrar(String usuarioId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_clave(usuarioId));
  }
}
