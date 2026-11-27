import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../tema.dart';

/// Pide confirmar un contacto con un código de 4 dígitos.
/// Devuelve true si el código escrito es el correcto.
///
/// En esta versión el envío es simulado: el código se muestra en el mismo
/// cuadro (no se manda por correo ni SMS). Con un servidor, aquí se enviaría de verdad.
Future<bool> verificarContacto(BuildContext context,
    {required String contacto}) async {
  final codigo = AppScope.leer(context).nuevoCodigoVerificacion();
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DialogoVerificacion(contacto: contacto, codigo: codigo),
  );
  return ok == true;
}

class _DialogoVerificacion extends StatefulWidget {
  const _DialogoVerificacion({required this.contacto, required this.codigo});

  final String contacto;
  final String codigo;

  @override
  State<_DialogoVerificacion> createState() => _DialogoVerificacionState();
}

class _DialogoVerificacionState extends State<_DialogoVerificacion> {
  final TextEditingController _texto = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _comprobar() {
    if (_texto.text.trim() == widget.codigo) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = 'El código no coincide. Inténtalo otra vez.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.c.tarjeta,
      title: Text('Verificar contacto', style: Tema.subtitulo()),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enviamos un código de 4 dígitos a ${widget.contacto}. '
            'Escríbelo para confirmar que el contacto es correcto.',
            style: Tema.cuerpo(),
          ),
          const SizedBox(height: 8),
          Text(
            'Demostración: el envío es simulado. Tu código es ${widget.codigo}.',
            style: Tema.cuerpo(color: context.c.textoSuave, tamano: 14),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _texto,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: InputDecoration(
              labelText: 'Código',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Después'),
        ),
        FilledButton(onPressed: _comprobar, child: const Text('Verificar')),
      ],
    );
  }
}

/// Cuadro con uno o más campos de contraseña. [alConfirmar] recibe los textos
/// y devuelve el mensaje de error (el cuadro sigue abierto) o null si todo salió bien.
Future<bool> pedirClaves(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required List<String> etiquetas,
  required String boton,
  required Future<String?> Function(List<String> valores) alConfirmar,
  bool peligro = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _DialogoClaves(
      titulo: titulo,
      mensaje: mensaje,
      etiquetas: etiquetas,
      boton: boton,
      alConfirmar: alConfirmar,
      peligro: peligro,
    ),
  );
  return ok == true;
}

class _DialogoClaves extends StatefulWidget {
  const _DialogoClaves({
    required this.titulo,
    required this.mensaje,
    required this.etiquetas,
    required this.boton,
    required this.alConfirmar,
    required this.peligro,
  });

  final String titulo;
  final String mensaje;
  final List<String> etiquetas;
  final String boton;
  final Future<String?> Function(List<String> valores) alConfirmar;
  final bool peligro;

  @override
  State<_DialogoClaves> createState() => _DialogoClavesState();
}

class _DialogoClavesState extends State<_DialogoClaves> {
  late final List<TextEditingController> _campos = [
    for (final _ in widget.etiquetas) TextEditingController(),
  ];
  String? _error;
  bool _trabajando = false;

  @override
  void dispose() {
    for (final c in _campos) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmar() async {
    setState(() {
      _trabajando = true;
      _error = null;
    });
    final error = await widget.alConfirmar([for (final c in _campos) c.text]);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _trabajando = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.c.tarjeta,
      title: Text(widget.titulo, style: Tema.subtitulo()),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.mensaje, style: Tema.cuerpo()),
            const SizedBox(height: 12),
            for (var i = 0; i < _campos.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: _campos[i],
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: widget.etiquetas[i],
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            if (_error != null)
              Text(_error!,
                  style: TextStyle(
                      color: context.c.rojo, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              _trabajando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _trabajando ? null : _confirmar,
          style: widget.peligro
              ? FilledButton.styleFrom(backgroundColor: context.c.rojo)
              : null,
          child: Text(widget.boton),
        ),
      ],
    );
  }
}

/// Pregunta "¿seguro?" con dos botones. Devuelve true si se confirmó.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String boton,
  bool peligro = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.c.tarjeta,
      title: Text(titulo, style: Tema.subtitulo()),
      content: Text(mensaje, style: Tema.cuerpo()),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(boton,
              style: peligro ? TextStyle(color: context.c.rojo) : null),
        ),
      ],
    ),
  );
  return ok == true;
}
