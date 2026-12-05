import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Acciones que usan apps del teléfono: llamar, WhatsApp, compartir y leer en voz alta.
/// Si algo no está disponible (por ejemplo, en la web), devuelven false sin cerrar la app.
class Plataforma {
  Plataforma._();

  /// Número para enlaces: si tiene 10 dígitos se asume México (+52).
  static String _internacional(String telefono) {
    final d = telefono.replaceAll(RegExp(r'[^0-9+]'), '');
    if (d.startsWith('+')) return d.substring(1);
    return d.length == 10 ? '52$d' : d;
  }

  /// Llama (operación de [Plataforma]).
  static Future<bool> llamar(String telefono) async {
    try {
      return await launchUrl(Uri(scheme: 'tel', path: telefono.replaceAll(RegExp(r'[^0-9+]'), '')));
    } catch (e) {
      debugPrint('No se pudo llamar: $e');
      return false;
    }
  }

  /// Devuelve whatsapp (operación de [Plataforma]).
  static Future<bool> whatsapp(String telefono, {String mensaje = ''}) async {
    final uri = Uri.https('wa.me', '/${_internacional(telefono)}', mensaje.isEmpty ? null : {'text': mensaje});
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('No se pudo abrir WhatsApp: $e');
      return false;
    }
  }

  /// Comparte texto (operación de [Plataforma]).
  static Future<bool> compartirTexto(String texto, {String? asunto}) async {
    try {
      await SharePlus.instance.share(ShareParams(text: texto, subject: asunto));
      return true;
    } catch (e) {
      debugPrint('No se pudo compartir: $e');
      return false;
    }
  }

  /// Comparte archivo (operación de [Plataforma]).
  static Future<bool> compartirArchivo(Uint8List bytes, String nombre, {String mime = 'text/csv'}) async {
    try {
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, name: nombre, mimeType: mime)],
        fileNameOverrides: [nombre],
        subject: nombre,
      ));
      return true;
    } catch (e) {
      debugPrint('No se pudo compartir el archivo: $e');
      return false;
    }
  }

  static FlutterTts? _tts;

  /// Lee el texto en voz alta en español (modo fácil).
  static Future<void> leer(String texto) async {
    try {
      final tts = _tts ??= FlutterTts();
      await tts.setLanguage('es-MX');
      await tts.setSpeechRate(0.45);
      await tts.stop();
      await tts.speak(texto);
    } catch (e) {
      debugPrint('No se pudo leer en voz alta: $e');
    }
  }
}
