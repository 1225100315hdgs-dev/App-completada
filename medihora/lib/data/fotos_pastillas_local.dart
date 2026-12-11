import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fotos de cada medicamento (la pastilla o la caja), guardadas solo en este
/// teléfono (nuevo en la versión 2.9).
///
/// Ayudan a reconocer qué pastilla tomar, sobre todo cuando hay varias parecidas.
/// Se guardan reducidas (unos 50 KB) y nunca se suben al servidor.
class FotosPastillasLocal {
  FotosPastillasLocal._();

  static final Map<String, Uint8List?> _cache = {};

  /// Cambia cada vez que se guarda o borra una foto, para refrescar la pantalla.
  static final ValueNotifier<int> cambios = ValueNotifier<int>(0);

  static String _clave(String usuarioId, String medicamentoId) => 'medihora_foto_${usuarioId}_$medicamentoId';

  /// Lee la foto (null si no hay).
  static Future<Uint8List?> leer(String usuarioId, String medicamentoId) async {
    final clave = _clave(usuarioId, medicamentoId);
    if (_cache.containsKey(clave)) return _cache[clave];
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(clave);
    Uint8List? bytes;
    if (texto != null) {
      try {
        bytes = base64Decode(texto);
      } catch (_) {
        bytes = null;
      }
    }
    return _cache[clave] = bytes;
  }

  /// Guarda la foto.
  static Future<void> guardar(String usuarioId, String medicamentoId, Uint8List bytes) async {
    final prefs = await SharedPreferences.getInstance();
    final clave = _clave(usuarioId, medicamentoId);
    await prefs.setString(clave, base64Encode(bytes));
    _cache[clave] = bytes;
    cambios.value++;
  }

  /// Borra la foto.
  static Future<void> borrar(String usuarioId, String medicamentoId) async {
    final prefs = await SharedPreferences.getInstance();
    final clave = _clave(usuarioId, medicamentoId);
    await prefs.remove(clave);
    _cache[clave] = null;
    cambios.value++;
  }
}
