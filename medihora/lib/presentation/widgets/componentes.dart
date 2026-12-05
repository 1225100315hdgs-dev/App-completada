import 'package:flutter/material.dart';

import '../../domain/entities/medicamento.dart';
import '../../domain/value_objects/estados.dart';
import '../tema.dart';

/// Tarjeta redondeada donde van las listas y los formularios.
/// En modo claro lleva una sombra suave; en modo oscuro, solo el borde.
class MediTarjeta extends StatelessWidget {
  /// Crea [MediTarjeta] con los datos indicados.
  const MediTarjeta({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.bordeColor,
    this.degradado,
    this.onTap,
    this.radio = 22,
  });

  /// Contenido que se muestra dentro.
  final Widget child;
  /// Padding de [MediTarjeta].
  final EdgeInsets padding;

  /// Si es null usa el color de tarjeta del modo actual.
  final Color? color;
  /// Borde color de [MediTarjeta].
  final Color? bordeColor;
  /// Degradado de colores de fondo.
  final Gradient? degradado;
  /// Acción al tocar.
  final VoidCallback? onTap;
  /// Radio de [MediTarjeta].
  final double radio;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final forma = BorderRadius.circular(radio);
    final caja = AnimatedContainer(
      duration: Tema.rapida,
      curve: Tema.curva,
      padding: padding,
      decoration: BoxDecoration(
        color: degradado == null ? (color ?? c.tarjeta) : null,
        gradient: degradado,
        borderRadius: forma,
        border: degradado != null
            ? null
            : Border.all(color: bordeColor ?? c.borde.withAlpha(context.esOscuro ? 255 : 170)),
        boxShadow: context.esOscuro
            ? const <BoxShadow>[]
            : [
                BoxShadow(color: c.sombra, blurRadius: 24, offset: const Offset(0, 8)),
              ],
      ),
      child: child,
    );
    if (onTap == null) return caja;
    return Material(
      color: Colors.transparent,
      borderRadius: forma,
      child: InkWell(borderRadius: forma, onTap: onTap, child: caja),
    );
  }
}

/// Campo de texto con su etiqueta arriba (siempre visible, no solo el hint).
class MediCampo extends StatelessWidget {
  /// Crea [MediCampo] con los datos indicados.
  const MediCampo({
    super.key,
    required this.etiqueta,
    required this.controller,
    this.hint,
    this.icono,
    this.obscuro = false,
    this.maxLineas = 1,
    this.validator,
    this.soloLectura = false,
    this.onTap,
    this.teclado,
    this.sufijo,
  });

  /// Etiqueta visible de [MediCampo].
  final String etiqueta;
  /// Controller de [MediCampo].
  final TextEditingController controller;
  /// Hint de [MediCampo].
  final String? hint;
  /// Ícono que se muestra.
  final IconData? icono;
  /// Indica si está obscuro.
  final bool obscuro;
  /// Número de max lineas.
  final int maxLineas;
  /// Función para validator.
  final String? Function(String?)? validator;
  /// Indica si está solo lectura.
  final bool soloLectura;
  /// Acción al tocar.
  final VoidCallback? onTap;
  /// Teclado de [MediCampo].
  final TextInputType? teclado;
  /// Texto que se muestra al final.
  final Widget? sufijo;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    OutlineInputBorder borde(Color color, [double ancho = 1.3]) => OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: color, width: ancho),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: Tema.etiqueta(tamano: 14, color: c.textoSuave)),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            obscureText: obscuro,
            maxLines: maxLineas,
            validator: validator,
            readOnly: soloLectura,
            onTap: onTap,
            keyboardType: teclado,
            style: Tema.cuerpo(tamano: 17),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: Tema.cuerpo(tamano: 16, color: c.textoSuave.withAlpha(180)),
              prefixIcon: icono == null ? null : Icon(icono, size: 22, color: c.textoSuave),
              suffixIcon: sufijo,
              filled: true,
              fillColor: c.campo,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: borde(c.borde),
              enabledBorder: borde(c.borde),
              focusedBorder: borde(c.primario, 2.4),
              errorBorder: borde(c.rojo),
              focusedErrorBorder: borde(c.rojo, 2.4),
              errorStyle: TextStyle(fontSize: 14, color: c.rojo, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mensaje de error visible (rojo suave con icono) para formularios.
class MensajeError extends StatelessWidget {
  /// Crea [MensajeError] con los datos indicados.
  const MensajeError(this.texto, {super.key});

  /// Texto que se muestra.
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.rojoSuave,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.rojo.withAlpha(110)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: c.rojo),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(color: c.rojo, fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón principal azul de ancho completo (Iniciar sesión, Guardar).
class BotonPrimario extends StatelessWidget {
  /// Crea [BotonPrimario] con los datos indicados.
  const BotonPrimario({super.key, required this.texto, required this.onPressed, this.icono});

  /// Texto que se muestra.
  final String texto;
  /// Acción al presionar.
  final VoidCallback? onPressed;
  /// Ícono que se muestra.
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final estilo = FilledButton.styleFrom(
      backgroundColor: c.primario,
      foregroundColor: c.sobrePrimario,
    );
    return icono == null
        ? FilledButton(onPressed: onPressed, style: estilo, child: Text(texto))
        : FilledButton.icon(
            onPressed: onPressed,
            style: estilo,
            icon: Icon(icono, size: 24),
            label: Text(texto),
          );
  }
}

/// Botón verde: confirmar una toma ("Ya lo tomé").
class BotonExito extends StatelessWidget {
  /// Crea [BotonExito] con los datos indicados.
  const BotonExito({super.key, required this.texto, required this.onPressed, this.icono});

  /// Texto que se muestra.
  final String texto;
  /// Acción al presionar.
  final VoidCallback? onPressed;
  /// Ícono que se muestra.
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: c.verde,
        foregroundColor: c.sobreVerde,
        minimumSize: const Size.fromHeight(56),
      ),
      icon: Icon(icono ?? Icons.check_circle_rounded, size: 26),
      label: Text(texto),
    );
  }
}

/// Botón con borde (acciones secundarias: Posponer, Probar aviso).
/// Con `peligro: true` se pinta en rojo (Cerrar sesión, Eliminar).
class BotonSecundario extends StatelessWidget {
  /// Crea [BotonSecundario] con los datos indicados.
  const BotonSecundario({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.peligro = false,
    this.sobreOscuro = false,
  });

  /// Texto que se muestra.
  final String texto;
  /// Acción al presionar.
  final VoidCallback? onPressed;
  /// Ícono que se muestra.
  final IconData? icono;
  /// Indica si está peligro.
  final bool peligro;

  /// Para usarlo sobre fondos de color (pantalla de aviso).
  final bool sobreOscuro;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = sobreOscuro ? Colors.white : (peligro ? c.rojo : c.primario);
    final estilo = OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withAlpha(peligro ? 150 : 255), width: 1.8),
    );
    return icono == null
        ? OutlinedButton(onPressed: onPressed, style: estilo, child: Text(texto))
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: estilo,
            icon: Icon(icono, size: 24),
            label: Text(texto),
          );
  }
}

/// Botón flotante con texto: "Agregar medicina" se entiende sin adivinar el "+".
class MediFab extends StatelessWidget {
  /// Crea [MediFab] con los datos indicados.
  const MediFab({super.key, required this.onPressed, required this.texto});

  /// Acción al presionar.
  final VoidCallback onPressed;
  /// Texto que se muestra.
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return FloatingActionButton.extended(
      onPressed: onPressed,
      backgroundColor: c.primario,
      foregroundColor: c.sobrePrimario,
      elevation: 3,
      icon: const Icon(Icons.add_rounded, size: 26),
      label: Text(texto, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
    );
  }
}

/// Flecha de volver, arriba a la izquierda, con área táctil grande.
class BotonVolver extends StatelessWidget {
  /// Crea [BotonVolver] con los datos indicados.
  const BotonVolver({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return IconButton(
      onPressed: () => Navigator.of(context).maybePop(),
      icon: Icon(Icons.arrow_back_rounded, color: c.primarioOscuro, size: 26),
      style: IconButton.styleFrom(
        backgroundColor: c.primarioSuave,
        minimumSize: const Size(48, 48),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
      ),
      tooltip: 'Volver',
    );
  }
}

/// Etiqueta de estado de una toma: Pendiente / Tomado / Omitida.
/// Lleva icono y color para que no dependa solo del color.
class EstadoChip extends StatelessWidget {
  /// Crea [EstadoChip] con los datos indicados.
  const EstadoChip({super.key, required this.estado, this.proxima = false});

  /// Estado actual de [EstadoChip].
  final EstadoToma estado;

  /// Una toma pendiente que todavía no llega a su hora se muestra como "Próxima" (azul).
  final bool proxima;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final String texto;
    final IconData icono;
    final Color color;
    final Color fondo;
    switch (estado) {
      case EstadoToma.pendiente:
        texto = proxima ? 'Próxima' : 'Pendiente';
        icono = proxima ? Icons.upcoming_outlined : Icons.schedule;
        color = proxima ? c.azul : c.ambar;
        fondo = proxima ? c.azulSuave : c.ambarSuave;
      case EstadoToma.tomada:
        texto = 'Tomada';
        icono = Icons.check_circle;
        color = c.verde;
        fondo = c.verdeSuave;
      case EstadoToma.omitida:
        texto = 'Omitida';
        icono = Icons.cancel;
        color = c.rojo;
        fondo = c.rojoSuave;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 18, color: color),
          const SizedBox(width: 5),
          Text(texto, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// Indicación con alimentos e información adicional de una medicina (solo lo que tenga).
class DetallesMedicina extends StatelessWidget {
  /// Crea [DetallesMedicina] con los datos indicados.
  const DetallesMedicina({
    super.key,
    required this.medicamento,
    this.color,
    this.tamano = 14,
  });

  /// Medicamento relacionado de [DetallesMedicina].
  final Medicamento medicamento;
  /// Color principal de [DetallesMedicina].
  final Color? color;
  /// Tamaño en píxeles.
  final double tamano;

  Widget _fila(IconData icono, String texto, Color col) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: tamano + 3, color: col),
          const SizedBox(width: 6),
          Expanded(child: Text(texto, style: Tema.cuerpo(color: col, tamano: tamano))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final col = color ?? context.c.textoSuave;
    final indicacion = medicamento.indicacionAlimento;
    final info = medicamento.informacionAdicional?.trim();
    final filas = <Widget>[
      if (indicacion != null) _fila(Icons.restaurant_outlined, indicacion.etiqueta, col),
      if (info != null && info.isNotEmpty) _fila(Icons.notes, info, col),
    ];
    if (filas.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: filas);
  }
}
