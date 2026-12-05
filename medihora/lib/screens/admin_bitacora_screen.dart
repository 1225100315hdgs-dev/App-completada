import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/entities/evento_bitacora.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';

const Map<String, String> _acciones = {
  'iniciar_sesion': 'Inició sesión',
  'cerrar_sesion': 'Cerró sesión',
  'registrar': 'Creó su cuenta',
  'crear': 'Creó',
  'editar': 'Editó',
  'eliminar': 'Eliminó',
  'desactivar': 'Desactivó',
  'guardar': 'Guardó',
  'revocar': 'Revocó',
  'autorizar': 'Autorizó',
  'confirmar': 'Confirmó',
  'omitir': 'Omitió',
  'corregir': 'Corrigió',
  'atender': 'Atendió',
  'desbloquear': 'Desbloqueó',
  'editar_perfil': 'Editó su perfil',
  'cambiar_contrasena': 'Cambió su contraseña',
};

const Map<String, String> _entidades = {
  'usuario': 'cuenta',
  'medicamento': 'medicamento',
  'toma': 'dosis',
  'cuidador': 'cuidador',
  'profesional': 'profesional',
  'observacion': 'observación',
  'alerta': 'alerta',
  'catalogo': 'catálogo',
  'logro': 'logro',
  'recompensa': 'recompensa',
  'configuracion': 'configuración',
};

IconData _icono(String entidad) {
  switch (entidad) {
    case 'usuario':
      return Icons.person_rounded;
    case 'medicamento':
    case 'catalogo':
      return Icons.medication_rounded;
    case 'toma':
      return Icons.task_alt_rounded;
    case 'cuidador':
      return Icons.family_restroom_rounded;
    case 'profesional':
    case 'observacion':
      return Icons.medical_services_rounded;
    case 'alerta':
      return Icons.crisis_alert_rounded;
    case 'logro':
    case 'recompensa':
      return Icons.emoji_events_rounded;
    default:
      return Icons.settings_rounded;
  }
}

/// Una línea de la bitácora (también se usa en el panel del administrador).
class FilaEvento extends StatelessWidget {
  /// Crea [FilaEvento] con los datos indicados.
  const FilaEvento({super.key, required this.evento});

  /// Evento de [FilaEvento].
  final EventoBitacora evento;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final e = evento;
    final quien = e.usuarioId == null ? 'Sistema' : (app.usuarioPorId(e.usuarioId!)?.nombre ?? 'Cuenta');
    final accion = _acciones[e.accion] ?? e.accion;
    final entidad = (e.accion == 'iniciar_sesion' ||
            e.accion == 'cerrar_sesion' ||
            e.accion == 'registrar' ||
            e.accion == 'editar_perfil' ||
            e.accion == 'cambiar_contrasena')
        ? ''
        : ' ${_entidades[e.entidad] ?? e.entidad}';
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: c.primarioSuave, borderRadius: BorderRadius.circular(11)),
        child: Icon(_icono(e.entidad), size: 20, color: c.primario),
      ),
      title: Text('$quien · $accion$entidad', style: Tema.cuerpo(tamano: 14.5).copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(
        '${formatoFecha(e.fecha)} ${formatoHora12(e.fecha.hour, e.fecha.minute)}'
        '${e.detalle == null ? '' : ' · ${e.detalle}'}',
        style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5),
      ),
    );
  }
}

/// Bitácora de actividad (solo consulta). No se puede editar ni borrar.
class AdminBitacoraScreen extends StatefulWidget {
  /// Crea [AdminBitacoraScreen] con los datos indicados.
  const AdminBitacoraScreen({super.key, this.conVolver = false});

  /// Indica si con volver.
  final bool conVolver;

  @override
  State<AdminBitacoraScreen> createState() => _AdminBitacoraScreenState();
}

class _AdminBitacoraScreenState extends State<AdminBitacoraScreen> {
  String? _entidad;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final todos = app.bitacora;
    final lista = _entidad == null ? todos : todos.where((e) => e.entidad == _entidad).toList();
    final entidades = todos.map((e) => e.entidad).toSet().toList()..sort();
    return MediPagina(
      ancho: 1000,
      titulo: 'Actividad',
      subtitulo: 'Bitácora protegida: solo se agregan registros',
      accionSuperior: widget.conVolver ? const BotonVolver() : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Todo'),
                  selected: _entidad == null,
                  onSelected: (_) => setState(() => _entidad = null),
                ),
                for (final e in entidades)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(_entidades[e] ?? e),
                      selected: _entidad == e,
                      onSelected: (_) => setState(() => _entidad = e),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: lista.isEmpty
                ? const EstadoVacio(icono: Icons.history_rounded, titulo: 'Sin actividad registrada')
                : MediTarjeta(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: ListView.builder(
                      itemCount: lista.length,
                      itemBuilder: (_, i) => FilaEvento(evento: lista[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
