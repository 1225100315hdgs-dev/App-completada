import 'package:flutter/material.dart';

import '../domain/entities/medicamento.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/medi_pagina.dart';
import 'rutas.dart';

enum _Filtro { activos, inactivos, todos }

/// "Medicamentos": lista con búsqueda y filtro de activos e inactivos.
/// Acciones: consultar (detalle), crear, editar y desactivar (no se borra:
/// así se conserva el historial de tomas).
class MedicamentosScreen extends StatefulWidget {
  /// Crea [MedicamentosScreen] con los datos indicados.
  const MedicamentosScreen({super.key});

  @override
  State<MedicamentosScreen> createState() => _MedicamentosScreenState();
}

class _MedicamentosScreenState extends State<MedicamentosScreen> {
  final TextEditingController _busqueda = TextEditingController();
  _Filtro _filtro = _Filtro.activos;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _desactivar(Medicamento m) async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    final ok = await confirmar(
      context,
      titulo: '¿Desactivar ${m.nombre}?',
      mensaje: 'Dejará de generar tomas y avisos. Tu historial de tomas se conserva '
          'y puedes reactivarla cuando quieras.',
      boton: 'Desactivar',
      peligro: true,
    );
    if (!ok) return;
    await app.desactivarMedicamento(m.id);
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${m.nombre} se desactivó.')));
  }

  Future<void> _reactivar(Medicamento m) async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    await app.reactivarMedicamento(m.id);
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${m.nombre} está activa otra vez.')));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final texto = _busqueda.text.trim().toLowerCase();

    final todas = app.medicamentos;
    final lista = todas.where((m) {
      if (_filtro == _Filtro.activos && !m.activo) return false;
      if (_filtro == _Filtro.inactivos && m.activo) return false;
      return texto.isEmpty || m.nombre.toLowerCase().contains(texto);
    }).toList()
      ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));

    return MediPagina(
      titulo: 'Medicamentos',
      subtitulo: todas.length == 1 ? '1 medicamento' : '${todas.length} medicamentos',
      fab: MediFab(
        texto: 'Agregar medicina',
        onPressed: () => Navigator.of(context).pushNamed(rutaNuevaMedicina),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _busqueda,
            onChanged: (_) => setState(() {}),
            style: Tema.cuerpo(tamano: 18),
            decoration: InputDecoration(
              hintText: 'Buscar por nombre',
              prefixIcon: Icon(Icons.search, color: c.primario),
              suffixIcon: texto.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar búsqueda',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_busqueda.clear),
                    ),
              filled: true,
              fillColor: c.campo,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: c.borde),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final f in _Filtro.values)
                ChoiceChip(
                  label: Text(switch (f) {
                    _Filtro.activos => 'Activos',
                    _Filtro.inactivos => 'Inactivos',
                    _Filtro.todos => 'Todos',
                  }),
                  selected: _filtro == f,
                  onSelected: (_) => setState(() => _filtro = f),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: lista.isEmpty
                ? EstadoVacio(
                    icono: Icons.medication_outlined,
                    titulo: todas.isEmpty
                        ? 'Aún no tienes medicamentos'
                        : 'No hay medicamentos con ese filtro',
                    mensaje: todas.isEmpty
                        ? 'Toca «Agregar medicina» para empezar.'
                        : 'Cambia la búsqueda o el filtro.',
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 96),
                    children: [
                      for (final m in lista)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _TarjetaMedicamento(
                            medicamento: m,
                            onAbrir: () => Navigator.of(context).pushNamed(
                                rutaDetalleMedicamento,
                                arguments: m.id),
                            onEditar: () => Navigator.of(context)
                                .pushNamed(rutaNuevaMedicina, arguments: m.id),
                            onDesactivar: () => _desactivar(m),
                            onReactivar: () => _reactivar(m),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaMedicamento extends StatelessWidget {
  const _TarjetaMedicamento({
    required this.medicamento,
    required this.onAbrir,
    required this.onEditar,
    required this.onDesactivar,
    required this.onReactivar,
  });

  final Medicamento medicamento;
  final VoidCallback onAbrir;
  final VoidCallback onEditar;
  final VoidCallback onDesactivar;
  final VoidCallback onReactivar;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final m = medicamento;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onAbrir,
      child: MediTarjeta(
        padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: m.activo ? c.primarioSuave : c.campo,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.medication,
                  color: m.activo ? c.primario : c.textoSuave, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.nombre, style: Tema.subtitulo(tamano: 20)),
                  Text(m.dosis.texto,
                      style: Tema.cuerpo(color: c.textoSuave, tamano: 15)),
                  Text(
                    m.horariosAdicionales.isEmpty
                        ? '${m.horario.formato12} · ${m.horario.descripcionFrecuencia}'
                        : ([m.horario, ...m.horariosAdicionales].map((h) => h.formato12).join(', ')),
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 14),
                  ),
                  if (m.existencias != null)
                    Text(
                      m.pocasExistencias
                          ? 'Quedan pocas existencias'
                          : 'Existencias: ${m.existencias!.toStringAsFixed(m.existencias! == m.existencias!.roundToDouble() ? 0 : 1)}',
                      style: Tema.cuerpo(
                          color: m.pocasExistencias ? c.ambar : c.textoSuave, tamano: 13),
                    ),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: m.activo ? c.verdeSuave : c.ambarSuave,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      m.activo ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                        color: m.activo ? c.verde : c.ambar,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Más opciones',
              color: c.tarjeta,
              icon: const Icon(Icons.more_vert, size: 28),
              onSelected: (valor) {
                switch (valor) {
                  case 'ver':
                    onAbrir();
                  case 'editar':
                    onEditar();
                  case 'desactivar':
                    onDesactivar();
                  case 'reactivar':
                    onReactivar();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem<String>(
                    value: 'ver',
                    child: Text('Ver detalle', style: TextStyle(fontSize: 16))),
                const PopupMenuItem<String>(
                    value: 'editar',
                    child: Text('Editar', style: TextStyle(fontSize: 16))),
                if (m.activo)
                  PopupMenuItem<String>(
                    value: 'desactivar',
                    child: Text('Desactivar',
                        style: TextStyle(fontSize: 16, color: c.rojo)),
                  )
                else
                  const PopupMenuItem<String>(
                      value: 'reactivar',
                      child: Text('Reactivar', style: TextStyle(fontSize: 16))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
