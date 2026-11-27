import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Toma o elige la foto de una receta y lee su texto EN EL TELÉFONO
/// (ML Kit, sin internet). La imagen no se sube ni se guarda: el archivo
/// temporal se borra en cuanto se lee.
class OcrReceta {
  const OcrReceta._();

  /// ML Kit solo existe en Android e iPhone.
  static bool get disponible => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Devuelve el texto leído, '' si no encontró texto, o null si la persona canceló.
  static Future<String?> leer({required bool camara}) async {
    if (!disponible) return null;
    final foto = await ImagePicker().pickImage(
      source: camara ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 92,
      requestFullMetadata: false,
    );
    if (foto == null) return null;
    final reconocedor = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final resultado = await reconocedor.processImage(InputImage.fromFilePath(foto.path));
      return _ordenarPorRenglones(resultado);
    } finally {
      await reconocedor.close();
      try {
        await File(foto.path).delete();
      } catch (_) {
        // Si el sistema ya lo borró, no pasa nada.
      }
    }
  }

  /// ML Kit entrega bloques; aquí se ordenan de arriba a abajo y se unen las
  /// partes que están en el mismo renglón ("Paracetamol 500 mg ...  1 tab c/8 h").
  static String _ordenarPorRenglones(RecognizedText texto) {
    final lineas = [
      for (final b in texto.blocks)
        for (final l in b.lines) l,
    ];
    if (lineas.isEmpty) return texto.text;
    lineas.sort((a, b) => a.boundingBox.top.compareTo(b.boundingBox.top));

    final renglones = <List<TextLine>>[];
    for (final l in lineas) {
      final centro = l.boundingBox.center.dy;
      final alto = l.boundingBox.height;
      final mismo = renglones.isNotEmpty &&
          (renglones.last.first.boundingBox.center.dy - centro).abs() < alto * 0.5;
      if (mismo) {
        renglones.last.add(l);
      } else {
        renglones.add([l]);
      }
    }
    return renglones.map((r) {
      r.sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
      return r.map((l) => l.text).join('  ');
    }).join('\n');
  }
}
