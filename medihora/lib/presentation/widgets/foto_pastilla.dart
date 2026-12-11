import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/fotos_pastillas_local.dart';
import '../app_scope.dart';
import '../tema.dart';

/// Miniatura de la foto de un medicamento (nueva en la versión 2.9).
///
/// Si no hay foto muestra un ícono. Con [editable] permite tomarla con la
/// cámara, elegirla de la galería o quitarla.
class FotoPastilla extends StatelessWidget {
  /// Crea [FotoPastilla] con los datos indicados.
  const FotoPastilla({super.key, required this.medicamentoId, this.tamano = 48, this.editable = false});

  /// Medicamento del que se muestra la foto.
  final String medicamentoId;

  /// Lado del cuadro.
  final double tamano;

  /// Permite cambiar la foto al tocarla.
  final bool editable;

  Future<void> _cambiar(BuildContext context, String usuarioId, bool hayFoto) async {
    final opcion = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded),
            title: const Text('Tomar foto de la pastilla o la caja'),
            onTap: () => Navigator.of(ctx).pop('camara'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded),
            title: const Text('Elegir de la galería'),
            onTap: () => Navigator.of(ctx).pop('galeria'),
          ),
          if (hayFoto)
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Quitar foto'),
              onTap: () => Navigator.of(ctx).pop('quitar'),
            ),
        ]),
      ),
    );
    if (opcion == null) return;
    if (opcion == 'quitar') {
      await FotosPastillasLocal.borrar(usuarioId, medicamentoId);
      return;
    }
    try {
      final foto = await ImagePicker().pickImage(
        source: opcion == 'camara' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 70,
        requestFullMetadata: false,
      );
      if (foto == null) return;
      await FotosPastillasLocal.guardar(usuarioId, medicamentoId, await foto.readAsBytes());
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir la cámara.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = AppScope.of(context).usuario;
    final c = context.c;
    if (usuario == null) return SizedBox(width: tamano, height: tamano);
    return ValueListenableBuilder<int>(
      valueListenable: FotosPastillasLocal.cambios,
      builder: (context, _, __) => FutureBuilder<Uint8List?>(
        future: FotosPastillasLocal.leer(usuario.id, medicamentoId),
        builder: (context, snap) {
          final bytes = snap.data;
          final cuadro = ClipRRect(
            borderRadius: BorderRadius.circular(tamano * 0.22),
            child: Container(
              width: tamano,
              height: tamano,
              color: c.primario.withValues(alpha: 0.10),
              child: bytes == null
                  ? Icon(editable ? Icons.add_a_photo_rounded : Icons.medication_rounded,
                      color: c.primario, size: tamano * 0.5)
                  : Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
            ),
          );
          if (!editable) {
            return Semantics(label: bytes == null ? 'Sin foto' : 'Foto del medicamento', child: cuadro);
          }
          return Semantics(
            button: true,
            label: bytes == null ? 'Agregar foto del medicamento' : 'Cambiar foto del medicamento',
            child: InkWell(
              borderRadius: BorderRadius.circular(tamano * 0.22),
              onTap: () => _cambiar(context, usuario.id, bytes != null),
              child: cuadro,
            ),
          );
        },
      ),
    );
  }
}
