import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/value_objects/viaje_guardado.dart';

/// Guarda el viaje en curso solo en este teléfono.
class ViajeLocal {
  /// Crea [ViajeLocal] con los datos indicados.
  const ViajeLocal();

  static String _clave(String usuarioId) => 'medihora_viaje_$usuarioId';

  /// Lee el viaje del usuario (null si no hay o está dañado).
  Future<ViajeGuardado?> leer(String usuarioId) async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_clave(usuarioId));
    if (texto == null) return null;
    try {
      return ViajeGuardado.deMapa(Map<String, Object?>.from(jsonDecode(texto) as Map));
    } catch (_) {
      return null;
    }
  }

  /// Guarda el viaje del usuario.
  Future<void> guardar(String usuarioId, ViajeGuardado viaje) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clave(usuarioId), jsonEncode(viaje.aMapa()));
  }

  /// Borra el viaje del usuario.
  Future<void> borrar(String usuarioId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_clave(usuarioId));
  }
}
