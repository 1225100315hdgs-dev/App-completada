import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/errores.dart';
import 'data/adapters/alerta_simulada_adapter.dart';
import 'data/adapters/aviso_en_app_adapter.dart';
import 'data/auth/auth_local.dart';
import 'data/datos_demo.dart';
import 'data/local_medihora_repository.dart';
import 'data/notificaciones/notificador_local.dart';
import 'data/notificaciones/push_firebase.dart';
import 'data/supabase/auth_supabase.dart';
import 'data/supabase/supabase_medihora_repository.dart';
import 'domain/repositories/medihora_repository.dart';
import 'domain/services/auth_service.dart';
import 'presentation/app_state.dart';
import 'presentation/notificaciones_rutas.dart';
import 'presentation/widgets/aviso_dialogo.dart';
import 'screens/registro_rutas.dart';
import 'screens/splash_screen.dart';

/// Aquí se "arma" la app: se elige qué implementación usa cada pieza.
///  - Con SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY (env.json): datos reales en Supabase.
///  - Sin ellas: modo local de demostración con cuentas de ejemplo.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final MediHoraRepository repo;
  final AuthService auth;
  if (ConfigApp.supabaseConfigurado && !ConfigApp.claveInsegura) {
    await Supabase.initialize(
      url: ConfigApp.supabaseUrl,
      publishableKey: ConfigApp.supabaseClavePublica,
    );
    final cliente = Supabase.instance.client;
    repo = SupabaseMediHoraRepository(cliente);
    auth = AuthSupabase(cliente, repo);
  } else {
    repo = LocalMediHoraRepository();
    auth = AuthLocal(repo);
  }

  // Notificaciones: recordatorios locales (app cerrada) y push con Firebase (si está configurado).
  final push = PushFirebase();
  await push.inicializar();

  final appState = AppState(
    repo: repo,
    auth: auth,
    dispositivo: NotificadorLocal(),
    push: push,
    avisos: AvisoEnAppAdapter(
      navigatorKey: navigatorKey,
      construirPantalla: (detalle) => AvisoDialogo(aviso: detalle),
    ),
    alertas: AlertaSimuladaAdapter(),
  );

  // Errores de conexión que no atrapó la pantalla: se avisan sin cerrar la app.
  PlatformDispatcher.instance.onError = (error, pila) {
    if (error is ErrorDatos) {
      appState.reportarError(error);
      mensajero.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.mensaje)));
      return true;
    }
    return false;
  };

  await appState.iniciar();
  if (!repo.remoto) {
    // Cuentas de ejemplo (paciente, cuidador, profesional y administrador).
    await sembrarDatosDemo(repo, DateTime.now());
  }

  // Al tocar una notificación (push o recordatorio local) se abre su pantalla.
  appState.aperturas.listen((payload) => abrirDesdePayload(navigatorKey, appState, payload));

  runApp(
    MediHoraApp(
      appState: appState,
      // Splashscreen -> (Login | panel según el tipo de usuario)
      home: const SplashScreen(),
      routes: rutasDeLaApp,
    ),
  );
}
