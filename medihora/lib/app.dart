import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'presentation/app_scope.dart';
import 'presentation/app_state.dart';
import 'presentation/tema.dart';

/// Llave del navegador: permite abrir el aviso desde fuera de las pantallas.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Permite mostrar mensajes (SnackBar) desde fuera de las pantallas.
final GlobalKey<ScaffoldMessengerState> mensajero = GlobalKey<ScaffoldMessengerState>();

/// Widget que muestra medi hora app.
class MediHoraApp extends StatelessWidget {
  /// Crea [MediHoraApp] con los datos indicados.
  const MediHoraApp({super.key, required this.appState, required this.home, this.routes = const {}});

  /// Estado global de la app.
  final AppState appState;

  /// Pantalla inicial; se define desde main.dart.
  final Widget home;

  /// Rutas con nombre (se definen en main.dart).
  final Map<String, WidgetBuilder> routes;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: appState,
      child: MaterialApp(
        title: 'MediHora',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: mensajero,
        theme: construirTema(Brightness.light),
        darkTheme: construirTema(Brightness.dark),
        themeMode: ThemeMode.system, // sigue la configuración del teléfono
        locale: const Locale('es', 'MX'),
        supportedLocales: const [Locale('es', 'MX'), Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: home,
        routes: routes,
        // Letra más grande (modo fácil / preferencia de tamaño). Respeta la
        // escala del teléfono y nunca la reduce.
        builder: (context, child) {
          final escala = AppScope.of(context).preferencias.escalaEfectiva;
          final mq = MediaQuery.of(context);
          if (escala <= 1.0) return child ?? const SizedBox.shrink();
          final base = mq.textScaler.scale(1.0);
          return MediaQuery(
            data: mq.copyWith(textScaler: TextScaler.linear((base * escala).clamp(1.0, 2.2))),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
