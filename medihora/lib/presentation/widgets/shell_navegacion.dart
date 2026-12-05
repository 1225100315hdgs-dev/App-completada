import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../app_state.dart';
import '../tema.dart';
import 'celebracion.dart';
import 'ui_kit.dart';

/// Una sección de la navegación: su icono, su nombre y la pantalla que muestra.
class DestinoShell {
  /// Crea [DestinoShell] con los datos indicados.
  const DestinoShell({
    required this.icono,
    required this.iconoActivo,
    required this.etiqueta,
    required this.pantalla,
    this.contador,
  });

  /// Ícono que se muestra.
  final IconData icono;
  /// Ícono de ícono activo.
  final IconData iconoActivo;
  /// Etiqueta visible de [DestinoShell].
  final String etiqueta;
  /// Pantalla de [DestinoShell].
  final Widget pantalla;

  /// Número para la insignia (por ejemplo, notificaciones sin leer).
  final int Function(AppState app)? contador;
}

/// Permite a una sección cambiar a otra (por ejemplo, los accesos rápidos de "Hoy").
class ShellScope extends InheritedWidget {
  /// Crea [ShellScope] con los datos indicados.
  const ShellScope({super.key, required this.irA, required super.child});

  /// Función para ir a.
  final void Function(int indice) irA;

  /// Devuelve maybe of.
  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) => false;
}

/// Navegación adaptable:
///  - Teléfono: barra inferior.
///  - Tablet / computadora (≥ 900 px): riel lateral con el logotipo.
/// Las pantallas se mantienen vivas (IndexedStack) y no pierden su estado.
class ShellNavegacion extends StatefulWidget {
  /// Crea [ShellNavegacion] con los datos indicados.
  const ShellNavegacion({super.key, required this.destinos, this.celebrar = false});

  /// Destinos de [ShellNavegacion].
  final List<DestinoShell> destinos;

  /// Muestra la animación de logros desbloqueados (paciente).
  final bool celebrar;

  @override
  State<ShellNavegacion> createState() => _ShellNavegacionState();
}

class _ShellNavegacionState extends State<ShellNavegacion> {
  int _indice = 0;
  AppState? _app;
  bool _mostrando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.celebrar || _app != null) return;
    _app = AppScope.leer(context);
    _app!.celebraciones.addListener(_alCelebrar);
  }

  @override
  void dispose() {
    _app?.celebraciones.removeListener(_alCelebrar);
    super.dispose();
  }

  Future<void> _alCelebrar() async {
    final app = _app;
    if (app == null || _mostrando || app.celebraciones.value.isEmpty || !mounted) return;
    _mostrando = true;
    final logros = app.celebraciones.value;
    app.celebracionesMostradas();
    await mostrarCelebracion(context, logros);
    _mostrando = false;
  }

  Widget _icono(DestinoShell d, AppState app, {required bool activo}) {
    final n = d.contador?.call(app) ?? 0;
    final icono = Icon(activo ? d.iconoActivo : d.icono);
    if (n <= 0) return icono;
    return Badge(label: Text(n > 99 ? '99+' : '$n'), child: icono);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final contenido = Column(
      children: [
        AnimatedSwitcher(
          duration: Tema.rapida,
          child: app.errorConexion == null
              ? const SizedBox.shrink()
              : SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: BannerConexion(
                      mensaje: app.errorConexion!,
                      alReintentar: app.recargarDatos,
                      alCerrar: app.descartarError,
                    ),
                  ),
                ),
        ),
        Expanded(
          child: IndexedStack(
            index: _indice,
            children: [for (final d in widget.destinos) d.pantalla],
          ),
        ),
      ],
    );

    return ShellScope(
      irA: (i) => setState(() => _indice = i),
      child: LayoutBuilder(builder: (context, r) {
        if (r.maxWidth >= 900) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  extended: r.maxWidth >= 1200,
                  minExtendedWidth: 230,
                  selectedIndex: _indice,
                  onDestinationSelected: (i) => setState(() => _indice = i),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: c.degradado,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(Icons.medication_rounded, color: Colors.white),
                        ),
                        if (r.maxWidth >= 1200) ...[
                          const SizedBox(width: 10),
                          Text('MediHora', style: Tema.subtitulo(tamano: 20)),
                        ],
                      ],
                    ),
                  ),
                  destinations: [
                    for (final d in widget.destinos)
                      NavigationRailDestination(
                        icon: _icono(d, app, activo: false),
                        selectedIcon: _icono(d, app, activo: true),
                        label: Text(d.etiqueta),
                      ),
                  ],
                ),
                VerticalDivider(width: 1, color: c.borde),
                Expanded(child: contenido),
              ],
            ),
          );
        }
        return Scaffold(
          body: contenido,
          bottomNavigationBar: NavigationBar(
            labelBehavior: widget.destinos.length > 5
                ? NavigationDestinationLabelBehavior.onlyShowSelected
                : NavigationDestinationLabelBehavior.alwaysShow,
            selectedIndex: _indice,
            onDestinationSelected: (i) => setState(() => _indice = i),
            destinations: [
              for (final d in widget.destinos)
                NavigationDestination(
                  icon: _icono(d, app, activo: false),
                  selectedIcon: _icono(d, app, activo: true),
                  label: d.etiqueta,
                ),
            ],
          ),
        );
      }),
    );
  }
}
