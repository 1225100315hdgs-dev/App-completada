import 'package:barcode/barcode.dart';
import 'package:flutter/material.dart';

/// Dibuja un código QR a partir de un texto, sin necesidad de internet.
///
/// Usa la librería `barcode` (la misma que usa el paquete `pdf`) para calcular
/// los módulos del código y los pinta con un [CustomPainter].
class CodigoQr extends StatelessWidget {
  /// Crea [CodigoQr] con los datos indicados.
  const CodigoQr({super.key, required this.datos, this.tamano = 220, this.semanticas});

  /// Texto que se codifica en el QR.
  final String datos;

  /// Ancho y alto del código en píxeles lógicos.
  final double tamano;

  /// Descripción para lectores de pantalla.
  final String? semanticas;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticas ?? 'Código QR',
      image: true,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: SizedBox.square(
          dimension: tamano,
          child: CustomPaint(painter: _PintorQr(datos)),
        ),
      ),
    );
  }
}

class _PintorQr extends CustomPainter {
  _PintorQr(this.datos);

  final String datos;

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()..color = Colors.black;
    final elementos = Barcode.qrCode(errorCorrectLevel: BarcodeQRCorrectionLevel.medium)
        .make(datos, width: size.width, height: size.height);
    for (final e in elementos) {
      if (e is BarcodeBar && e.black) {
        // Se agranda un poco cada módulo para que no queden líneas blancas entre ellos.
        canvas.drawRect(Rect.fromLTWH(e.left, e.top, e.width + 0.5, e.height + 0.5), pincel);
      }
    }
  }

  @override
  bool shouldRepaint(_PintorQr old) => old.datos != datos;
}
