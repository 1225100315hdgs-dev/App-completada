import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Escucha lo que dice la persona con el reconocimiento de voz del teléfono
/// (nuevo en la versión 2.9). En Android y iPhone funciona aun sin internet si
/// el teléfono tiene descargado el idioma español.
class Voz {
  Voz._();

  static final SpeechToText _stt = SpeechToText();
  static bool? _listo;

  /// Prepara el micrófono; devuelve false si el teléfono no lo permite.
  static Future<bool> preparar() async {
    if (_listo != null) return _listo!;
    try {
      _listo = await _stt.initialize();
    } catch (e) {
      debugPrint('Reconocimiento de voz no disponible: $e');
      _listo = false;
    }
    return _listo!;
  }

  /// Está escuchando.
  static bool get escuchando => _stt.isListening;

  /// Empieza a escuchar. [alParcial] recibe el texto mientras se habla y
  /// [alTerminar] la frase completa.
  static Future<void> escuchar({
    required void Function(String texto) alParcial,
    required void Function(String texto) alTerminar,
  }) async {
    if (!await preparar()) return;
    // Estos parámetros existen en todas las versiones 7.x (en las nuevas también
    // dentro de SpeechListenOptions).
    // ignore: deprecated_member_use
    await _stt.listen(
      // ignore: deprecated_member_use
      localeId: 'es_MX',
      // ignore: deprecated_member_use
      listenFor: const Duration(seconds: 12),
      // ignore: deprecated_member_use
      pauseFor: const Duration(seconds: 3),
      onResult: (SpeechRecognitionResult r) {
        if (r.finalResult) {
          alTerminar(r.recognizedWords);
        } else {
          alParcial(r.recognizedWords);
        }
      },
    );
  }

  /// Deja de escuchar.
  static Future<void> detener() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
