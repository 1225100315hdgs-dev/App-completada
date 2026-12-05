import 'package:flutter/material.dart';

import '../domain/services/auth_service.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Se abre al tocar el enlace de "recuperar contraseña" del correo (Supabase).
class NuevaContrasenaScreen extends StatefulWidget {
  /// Crea [NuevaContrasenaScreen] con los datos indicados.
  const NuevaContrasenaScreen({super.key});

  @override
  State<NuevaContrasenaScreen> createState() => _NuevaContrasenaScreenState();
}

class _NuevaContrasenaScreenState extends State<NuevaContrasenaScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _clave = TextEditingController();
  final TextEditingController _repetir = TextEditingController();
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _clave.dispose();
    _repetir.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await app.establecerNuevaContrasena(_clave.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _guardando = false;
        _error = error;
      });
      return;
    }
    mensajes.showSnackBar(const SnackBar(content: Text('Contraseña actualizada.')));
  }

  @override
  Widget build(BuildContext context) {
    return MediPagina(
      titulo: 'Contraseña nueva',
      subtitulo: 'Elige una contraseña segura para tu cuenta',
      ancho: 520,
      child: SingleChildScrollView(
        child: MediTarjeta(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MediCampo(
                  etiqueta: 'Contraseña nueva',
                  controller: _clave,
                  obscuro: true,
                  icono: Icons.lock_outline_rounded,
                  hint: 'Mínimo $largoMinimoContrasena caracteres con letras y números',
                  validator: (v) => validarContrasenaNueva(v ?? ''),
                ),
                MediCampo(
                  etiqueta: 'Repite la contraseña',
                  controller: _repetir,
                  obscuro: true,
                  icono: Icons.lock_outline_rounded,
                  validator: (v) => v != _clave.text ? 'Las contraseñas no coinciden.' : null,
                ),
                if (_error != null) MensajeError(_error!),
                BotonPrimario(
                  texto: _guardando ? 'Guardando...' : 'Guardar contraseña',
                  icono: Icons.check_rounded,
                  onPressed: _guardando ? null : _guardar,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: AppScope.leer(context).cancelarRecuperacion,
                  child: Text('Cancelar', style: Tema.cuerpo(color: context.c.textoSuave)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
