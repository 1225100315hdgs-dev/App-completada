import 'package:flutter/material.dart';

import '../domain/entities/medicamento_catalogo.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Catálogo de medicamentos (administrador): alta, edición y activación.
/// Los pacientes eligen de aquí el nombre al registrar una medicina.
class AdminCatalogoScreen extends StatefulWidget {
  /// Crea [AdminCatalogoScreen] con los datos indicados.
  const AdminCatalogoScreen({super.key, this.enPestana = false});

  /// Indica si está en pestaña.
  final bool enPestana;

  @override
  State<AdminCatalogoScreen> createState() => _AdminCatalogoScreenState();
}

class _AdminCatalogoScreenState extends State<AdminCatalogoScreen> {
  String _busqueda = '';

  Future<void> _editar([MediCatalogoArgs? args]) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FormularioCatalogo(actual: args?.medicamento),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final todos = app.catalogoMedicamentos;
    final q = _busqueda.toLowerCase();
    final lista = todos
        .where((m) => m.nombre.toLowerCase().contains(q) || m.presentacion.toLowerCase().contains(q))
        .toList();
    return MediPagina(
      ancho: 1000,
      titulo: 'Catálogo de medicamentos',
      subtitulo: '${todos.where((m) => m.activo).length} activos de ${todos.length}',
      accionSuperior: widget.enPestana ? null : const BotonVolver(),
      fab: MediFab(texto: 'Agregar', onPressed: () => _editar()),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _busqueda = v),
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o presentación',
              prefixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: lista.isEmpty
                ? const EstadoVacio(
                    icono: Icons.inventory_2_outlined,
                    titulo: 'Sin medicamentos',
                    mensaje: 'Agrega los medicamentos más usados para facilitar el registro.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: lista.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final m = lista[i];
                      return MediTarjeta(
                        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                        onTap: () => _editar(MediCatalogoArgs(m)),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: m.activo ? c.azulSuave : c.campo,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.medication_rounded, color: m.activo ? c.azul : c.textoSuave),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m.nombre, style: Tema.subtitulo(tamano: 16)),
                                  Text(
                                    [m.presentacion, if (m.descripcion != null) m.descripcion!].join(' · '),
                                    style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: m.activo,
                              onChanged: (v) => app.guardarMedicamentoCatalogo(
                                id: m.id,
                                nombre: m.nombre,
                                presentacion: m.presentacion,
                                descripcion: m.descripcion ?? '',
                                activo: v,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Medi catálogo args.
class MediCatalogoArgs {
  /// Crea [MediCatalogoArgs] con los datos indicados.
  const MediCatalogoArgs(this.medicamento);
  /// Medicamento relacionado de [MediCatalogoArgs].
  final MedicamentoCatalogo medicamento;
}

class _FormularioCatalogo extends StatefulWidget {
  const _FormularioCatalogo({this.actual});

  final MedicamentoCatalogo? actual;

  @override
  State<_FormularioCatalogo> createState() => _FormularioCatalogoState();
}

class _FormularioCatalogoState extends State<_FormularioCatalogo> {
  late final TextEditingController _nombre = TextEditingController(text: widget.actual?.nombre);
  late final TextEditingController _presentacion = TextEditingController(text: widget.actual?.presentacion);
  late final TextEditingController _descripcion = TextEditingController(text: widget.actual?.descripcion);
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _presentacion.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final nav = Navigator.of(context);
    final error = await AppScope.leer(context).guardarMedicamentoCatalogo(
      id: widget.actual?.id,
      nombre: _nombre.text,
      presentacion: _presentacion.text,
      descripcion: _descripcion.text,
      activo: widget.actual?.activo ?? true,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 0, 22, MediaQuery.viewInsetsOf(context).bottom + 22),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.actual == null ? 'Nuevo medicamento' : 'Editar medicamento', style: Tema.titulo(tamano: 22)),
            const SizedBox(height: 14),
            MediCampo(etiqueta: 'Nombre', controller: _nombre, icono: Icons.medication_outlined),
            MediCampo(
              etiqueta: 'Presentación',
              controller: _presentacion,
              icono: Icons.science_outlined,
              hint: 'Ej. Tableta 500 mg',
            ),
            MediCampo(etiqueta: 'Descripción (opcional)', controller: _descripcion, maxLineas: 2),
            Text(
              'El catálogo solo ayuda a escribir el nombre. La dosis y el horario siempre los '
              'indica el profesional de salud de cada paciente.',
              style: Tema.cuerpo(color: context.c.textoSuave, tamano: 13),
            ),
            const SizedBox(height: 14),
            if (_error != null) MensajeError(_error!),
            BotonPrimario(texto: 'Guardar', icono: Icons.save_rounded, onPressed: _guardar),
          ],
        ),
      ),
    );
  }
}
