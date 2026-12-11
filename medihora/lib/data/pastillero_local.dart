import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Qué compartimentos del pastillero ya se llenaron (solo en este teléfono).
class PastilleroLocal {
  /// Crea [PastilleroLocal] con los datos indicados.
  const PastilleroLocal();

  static String _clave(String usuarioId) => 'medihora_pastillero_$usuarioId';

  /// Lee el inicio del pastillero y las claves de los compartimentos llenos.
  Future<({DateTime? inicio, Set<String> llenos})> leer(String usuarioId) async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_clave(usuarioId));
    if (texto == null) return (inicio: null, llenos: <String>{});
    try {
      final m = Map<String, Object?>.from(jsonDecode(texto) as Map);
      final lista = m['llenos'];
      return (
        inicio: DateTime.tryParse('${m['inicio']}'),
        llenos: lista is List ? lista.map((e) => '$e').toSet() : <String>{},
      );
    } catch (_) {
      return (inicio: null, llenos: <String>{});
    }
  }

  /// Guarda el estado del pastillero.
  Future<void> guardar(String usuarioId, DateTime inicio, Set<String> llenos) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _clave(usuarioId), jsonEncode({'inicio': inicio.toIso8601String(), 'llenos': llenos.toList()}));
  }
}
