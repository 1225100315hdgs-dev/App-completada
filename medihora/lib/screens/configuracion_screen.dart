import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/value_objects/correo.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';
import 'rutas.dart';

/// "Perfil de usuario": consultar y editar nombre, edad y correo; cambiar la
/// contraseña, exportar los datos, cerrar sesión y eliminar la cuenta.
class ConfiguracionScreen extends StatefulWidget {
  /// Crea [ConfiguracionScreen] con los datos indicados.
  const ConfiguracionScreen({super.key});

  @override
  State<ConfiguracionScreen> createState() => _ConfiguracionScreenState();
}

class _ConfiguracionScreenState extends State<ConfiguracionScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _edad = TextEditingController();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _nacTexto = TextEditingController();
  final TextEditingController _telefono = TextEditingController();
  final TextEditingController _cedula = TextEditingController();
  final TextEditingController _especialidad = TextEditingController();
  String? _errorProfesional;
  bool _guardandoProfesional = false;
  DateTime? _nacimiento;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = AppScope.leer(context).usuario;
    if (u != null) {
      _nombre.text = u.nombre;
      _edad.text = u.edadEn(AppScope.leer(context).ahora).toString();
      _nacimiento = u.fechaNacimiento;
      if (u.fechaNacimiento != null) {
        _nacTexto.text = formatoFecha(u.fechaNacimiento!);
      }
      _correo.text = u.correo.valor;
      _telefono.text = u.telefono ?? '';
      final v = AppScope.leer(context).miVerificacion;
      _cedula.text = v?.cedula ?? '';
      _especialidad.text = v?.especialidad ?? '';
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _edad.dispose();
    _correo.dispose();
    _nacTexto.dispose();
    _telefono.dispose();
    _cedula.dispose();
    _especialidad.dispose();
    super.dispose();
  }

  Future<void> _elegirNacimiento() async {
    final ahora = AppScope.leer(context).ahora;
    final elegida = await showDatePicker(
      context: context,
      initialDate: _nacimiento ?? DateTime(ahora.year - 60, 1, 1),
      firstDate: DateTime(ahora.year - 120, 1, 1),
      lastDate: ahora,
      helpText: 'Fecha de nacimiento',
    );
    if (elegida == null || !mounted) return;
    setState(() {
      _nacimiento = elegida;
      _nacTexto.text = formatoFecha(elegida);
    });
  }

  Future<void> _guardar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await app.actualizarPerfil(
      nombre: _nombre.text,
      edad: _edad.text,
      fechaNacimiento: _nacimiento,
      correo: _correo.text,
    );
    final errorTel = error == null && _telefono.text.trim() != (app.usuario?.telefono ?? '')
        ? await app.actualizarTelefono(_telefono.text)
        : null;
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error ?? errorTel;
    });
    if (error == null && errorTel == null) {
      mensajes
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Perfil actualizado.')));
    }
  }

  Future<void> _cambiarContrasena() async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    final ok = await pedirClaves(
      context,
      titulo: 'Cambiar contraseña',
      mensaje: 'Escribe tu contraseña actual y la nueva.',
      etiquetas: const ['Contraseña actual', 'Contraseña nueva', 'Repite la nueva'],
      boton: 'Cambiar',
      alConfirmar: (v) async {
        if (v[1] != v[2]) return 'Las contraseñas nuevas no coinciden.';
        return app.cambiarContrasena(v[0], v[1]);
      },
    );
    if (ok) {
      mensajes
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Contraseña actualizada.')));
    }
  }

  Future<void> _guardarProfesional() async {
    final app = AppScope.leer(context);
    setState(() {
      _guardandoProfesional = true;
      _errorProfesional = null;
    });
    final error = await app.guardarDatosProfesional(
      cedula: _cedula.text,
      especialidad: _especialidad.text.trim().isEmpty ? null : _especialidad.text,
    );
    if (!mounted) return;
    setState(() {
      _guardandoProfesional = false;
      _errorProfesional = error;
    });
    if (error == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Datos profesionales guardados.')));
    }
  }

  Widget _tarjetaProfesional() {
    final app = AppScope.of(context);
    final c = context.c;
    final v = app.miVerificacion;
    final verificada = v?.verificada ?? false;
    return MediTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.badge_rounded, color: c.violeta),
            const SizedBox(width: 8),
            Expanded(child: Text('Datos profesionales', style: Tema.subtitulo(tamano: 17))),
            verificada
                ? Pastilla(texto: 'Verificada', icono: Icons.verified_rounded, color: c.verde, fondo: c.verdeSuave)
                : Pastilla(
                    texto: (v?.tieneCedula ?? false) ? 'En revisión' : 'Sin cédula',
                    color: c.ambar,
                    fondo: c.ambarSuave),
          ]),
          const SizedBox(height: 6),
          Text(
            app.configuracion.exigirVerificacion
                ? 'El administrador revisa tu cédula. Mientras no esté verificada no podrás ver a tus pacientes.'
                : 'El administrador puede revisar tu cédula para mostrarla como verificada.',
            style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5),
          ),
          const SizedBox(height: 12),
          MediCampo(
            etiqueta: 'Cédula profesional',
            controller: _cedula,
            icono: Icons.numbers_rounded,
            teclado: TextInputType.number,
          ),
          MediCampo(etiqueta: 'Especialidad (opcional)', controller: _especialidad, icono: Icons.school_outlined),
          Text('Si cambias la cédula, se vuelve a revisar.', style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
          const SizedBox(height: 10),
          if (_errorProfesional != null) MensajeError(_errorProfesional!),
          BotonSecundario(
            texto: _guardandoProfesional ? 'Guardando...' : 'Guardar datos profesionales',
            icono: Icons.save_outlined,
            onPressed: _guardandoProfesional ? null : _guardarProfesional,
          ),
        ],
      ),
    );
  }

  void _exportar() => Navigator.of(context).pushNamed(rutaExportarDatos);

  Future<void> _eliminarCuenta() async {
    final app = AppScope.leer(context);
    await pedirClaves(
      context,
      titulo: '¿Eliminar tu cuenta?',
      mensaje: 'Se borrarán tu cuenta y todos tus datos: medicamentos, historial de '
          'tomas, cuidadores, agua y comidas. No se puede deshacer. '
          'Escribe tu contraseña para confirmar.',
      etiquetas: const ['Contraseña'],
      boton: 'Eliminar cuenta',
      peligro: true,
      alConfirmar: (v) => app.eliminarCuenta(v[0]),
    );
  }

  Future<void> _probarAviso() async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    final ok = await app.simularAviso();
    if (!ok) {
      mensajes
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('No hay tomas pendientes hoy para probar el aviso.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final u = app.usuario;
    final esPaciente = u?.rol == RolUsuario.paciente;

    return MediPagina(
      ancho: 820,
      titulo: 'Perfil',
      subtitulo: 'Tu cuenta',
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          if (u != null)
            MediTarjeta(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: c.primarioSuave,
                          child: Text(
                            u.nombre.isEmpty ? '?' : u.nombre[0].toUpperCase(),
                            style: Tema.titulo(color: c.primarioOscuro, tamano: 28),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.nombre, style: Tema.titulo(tamano: 22)),
                              const SizedBox(height: 4),
                              RolChip(rol: u.rol),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    MediCampo(
                      etiqueta: 'Nombre',
                      controller: _nombre,
                      icono: Icons.badge_outlined,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Escribe tu nombre.' : null,
                    ),
                    MediCampo(
                      etiqueta: 'Fecha de nacimiento (toca para elegir)',
                      controller: _nacTexto,
                      hint: 'dd/mm/aaaa',
                      icono: Icons.cake_outlined,
                      soloLectura: true,
                      onTap: _elegirNacimiento,
                    ),
                    if (_nacimiento == null)
                      MediCampo(
                        etiqueta: 'Edad (o elige tu fecha de nacimiento)',
                        controller: _edad,
                        icono: Icons.numbers,
                        teclado: TextInputType.number,
                        validator: (v) {
                          final e = int.tryParse((v ?? '').trim());
                          return (e == null || e < 1 || e > 120)
                              ? 'Escribe una edad válida.'
                              : null;
                        },
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Edad: ${edadEn(_nacimiento!, app.ahora)} años (se calcula sola).',
                          style: Tema.cuerpo(color: c.textoSuave, tamano: 15),
                        ),
                      ),
                    MediCampo(
                      etiqueta: 'Correo',
                      controller: _correo,
                      icono: Icons.email_outlined,
                      teclado: TextInputType.emailAddress,
                      validator: (v) => Correo.tryParse(v ?? '') == null
                          ? 'Escribe un correo válido.'
                          : null,
                    ),
                    MediCampo(
                      etiqueta: 'Teléfono (opcional)',
                      controller: _telefono,
                      icono: Icons.phone_outlined,
                      teclado: TextInputType.phone,
                      hint: '10 dígitos',
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        esPaciente
                            ? 'Tus cuidadores podrán llamarte o escribirte por WhatsApp desde la app.'
                            : 'Lo verán las personas vinculadas contigo para poder contactarte.',
                        style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
                      ),
                    ),
                    if (app.modoRemoto)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Si cambias tu correo, te enviaremos un enlace para confirmarlo.',
                          style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
                        ),
                      ),
                    if (_error != null) MensajeError(_error!),
                    BotonPrimario(
                      texto: _guardando ? 'Guardando...' : 'Guardar cambios',
                      icono: Icons.check,
                      onPressed: _guardando ? null : _guardar,
                    ),
                  ],
                ),
              ),
            ),
          if (u?.rol == RolUsuario.profesional) ...[
            const SizedBox(height: 14),
            _tarjetaProfesional(),
          ],
          const SizedBox(height: 14),
          MediTarjeta(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: Icon(Icons.notifications_active_rounded, color: c.primario),
              title: Text('Configurar notificaciones', style: Tema.subtitulo(tamano: 16)),
              subtitle: const Text('Recordatorios, modo fácil, letra grande y tipos de aviso'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).pushNamed(rutaPreferenciasNotificaciones),
            ),
          ),
          const SizedBox(height: 14),
          if (esPaciente) ...[
            MediTarjeta(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final a in [
                    (Icons.family_restroom_rounded, 'Mis cuidadores', 'Quién recibe tus alertas', rutaCuidadores),
                    (Icons.medical_services_rounded, 'Profesionales de salud', 'Quién ve tu tratamiento', rutaProfesionales),
                    (Icons.emoji_events_rounded, 'Mi progreso y recompensas', 'Puntos, insignias y retos', rutaProgreso),
                    (Icons.notifications_rounded, 'Notificaciones', 'Tus avisos recientes', rutaNotificaciones),
                  ])
                    ListTile(
                      leading: Icon(a.$1, color: c.primario),
                      title: Text(a.$2, style: Tema.subtitulo(tamano: 16)),
                      subtitle: Text(a.$3),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).pushNamed(a.$4),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            MediTarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Avisos', style: Tema.subtitulo()),
                  const SizedBox(height: 6),
                  Text(
                    'Si no confirmas una toma a tiempo, se avisa a tus cuidadores.',
                    style: Tema.cuerpo(color: c.textoSuave),
                  ),
                  const SizedBox(height: 14),
                  BotonSecundario(
                    texto: 'Configurar avisos a cuidadores',
                    icono: Icons.tune,
                    onPressed: () => Navigator.of(context).pushNamed(rutaConfigAvisos),
                  ),
                  const SizedBox(height: 10),
                  BotonSecundario(
                    texto: 'Probar un aviso ahora',
                    icono: Icons.notifications_active_outlined,
                    onPressed: _probarAviso,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (u != null)
            MediTarjeta(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.public, color: c.primario, size: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Zona horaria', style: Tema.subtitulo()),
                        Text(
                          'Las tomas se programan y se confirman con la hora de tu teléfono: '
                          '${app.zonaDelDispositivo}.',
                          style: Tema.cuerpo(color: c.textoSuave, tamano: 15),
                        ),
                        if (app.zonaCambio) ...[
                          const SizedBox(height: 8),
                          Text('Tu perfil tenía ${u.zonaHoraria}.',
                              style: Tema.cuerpo(color: c.ambar, tamano: 14)),
                          const SizedBox(height: 8),
                          BotonSecundario(
                            texto: 'Usar la zona actual',
                            icono: Icons.sync,
                            onPressed: app.actualizarZona,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          MediTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Seguridad y datos', style: Tema.subtitulo()),
                const SizedBox(height: 12),
                BotonSecundario(
                  texto: 'Cambiar contraseña',
                  icono: Icons.lock_outline,
                  onPressed: _cambiarContrasena,
                ),
                if (esPaciente) ...[
                  const SizedBox(height: 10),
                  BotonSecundario(
                    texto: 'Exportar mis datos (PDF)',
                    icono: Icons.picture_as_pdf_outlined,
                    onPressed: _exportar,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          MediTarjeta(
            color: c.primarioSuave,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.health_and_safety_outlined, color: c.primarioOscuro),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'MediHora no sustituye las indicaciones de tu profesional de salud. '
                    'Tus datos de salud se tratan como información sensible.',
                    style: Tema.cuerpo(tamano: 14),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MediTarjeta(
            child: Row(
              children: [
                Icon(Icons.brightness_6_outlined, color: c.primario, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Apariencia', style: Tema.subtitulo()),
                      Text(
                        'La app usa el modo claro u oscuro de tu teléfono.',
                        style: Tema.cuerpo(color: c.textoSuave, tamano: 15),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BotonSecundario(
            texto: 'Cerrar sesión',
            icono: Icons.logout,
            peligro: true,
            onPressed: () => AppScope.leer(context).cerrarSesion(),
          ),
          const SizedBox(height: 10),
          BotonSecundario(
            texto: 'Eliminar mi cuenta',
            icono: Icons.delete_forever_outlined,
            peligro: true,
            onPressed: _eliminarCuenta,
          ),
        ],
      ),
    );
  }
}
