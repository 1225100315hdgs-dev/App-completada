import 'package:flutter/material.dart';

import '../tema.dart';

/// Página base: fondo del modo actual, encabezado con título grande, acción a la
/// izquierda (volver) y acciones a la derecha (notificaciones, filtros).
/// En teléfonos ocupa todo el ancho; en tablets y computadoras se centra con un
/// ancho cómodo ([ancho]).
class MediPagina extends StatelessWidget {
  /// Crea [MediPagina] con los datos indicados.
  const MediPagina({
    super.key,
    required this.child,
    this.titulo,
    this.subtitulo,
    this.accionSuperior,
    this.acciones = const <Widget>[],
    this.fab,
    this.ancho = 760,
    this.encabezado,
  });

  /// Contenido que se muestra dentro.
  final Widget child;
  /// Título que se muestra.
  final String? titulo;
  /// Texto secundario de [MediPagina].
  final String? subtitulo;

  /// Va arriba a la izquierda (volver).
  final Widget? accionSuperior;

  /// Van arriba a la derecha.
  final List<Widget> acciones;
  /// Fab de [MediPagina].
  final Widget? fab;

  /// Ancho máximo del contenido.
  final double ancho;

  /// Reemplaza el encabezado estándar (por ejemplo, un saludo con avatar).
  final Widget? encabezado;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final hayEncabezado =
        encabezado != null || titulo != null || accionSuperior != null || acciones.isNotEmpty;
    final margen = context.ancho >= 600 ? 28.0 : 18.0;
    return Scaffold(
      backgroundColor: c.fondo,
      floatingActionButton: fab,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ancho),
            child: Padding(
              padding: EdgeInsets.fromLTRB(margen, 12, margen, fab != null ? 6 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hayEncabezado)
                    encabezado ??
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (accionSuperior != null) ...[
                              accionSuperior!,
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: titulo == null
                                  ? const SizedBox.shrink()
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(titulo!, style: Tema.titulo(tamano: 26)),
                                        if (subtitulo != null)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 2),
                                            child: Text(
                                              subtitulo!,
                                              style: Tema.cuerpo(color: c.textoSuave, tamano: 15),
                                            ),
                                          ),
                                      ],
                                    ),
                            ),
                            ...acciones,
                          ],
                        ),
                  const SizedBox(height: 16),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
