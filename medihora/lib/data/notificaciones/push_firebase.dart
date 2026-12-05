import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../core/config.dart';
import '../../domain/services/servicio_push.dart';

/// Se ejecuta en segundo plano o con la app cerrada. El sistema operativo ya muestra
/// la notificación (el servidor envía título y texto discretos); aquí no hay nada más que hacer.
@pragma('vm:entry-point')
Future<void> manejarPushEnSegundoPlano(RemoteMessage mensaje) async {
  await PushFirebase.inicializarFirebase();
}

/// Push con Firebase Cloud Messaging (Android, iOS y Web Push).
class PushFirebase implements ServicioPush {
  final StreamController<String> _tokens = StreamController<String>.broadcast();
  final StreamController<MensajePush> _recibidos = StreamController<MensajePush>.broadcast();
  final StreamController<MensajePush> _abiertos = StreamController<MensajePush>.broadcast();
  bool _disponible = false;
  String? _token;

  /// Opciones de [PushFirebase].
  static FirebaseOptions? get opciones {
    if (ConfigFirebase.projectId.isEmpty || ConfigFirebase.senderId.isEmpty) return null;
    if (kIsWeb) {
      if (ConfigFirebase.webApiKey.isEmpty || ConfigFirebase.webAppId.isEmpty) return null;
      return FirebaseOptions(
        apiKey: ConfigFirebase.webApiKey,
        appId: ConfigFirebase.webAppId,
        messagingSenderId: ConfigFirebase.senderId,
        projectId: ConfigFirebase.projectId,
        authDomain: ConfigFirebase.webAuthDomain.isEmpty ? null : ConfigFirebase.webAuthDomain,
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (ConfigFirebase.androidApiKey.isEmpty || ConfigFirebase.androidAppId.isEmpty) return null;
        return FirebaseOptions(
          apiKey: ConfigFirebase.androidApiKey,
          appId: ConfigFirebase.androidAppId,
          messagingSenderId: ConfigFirebase.senderId,
          projectId: ConfigFirebase.projectId,
        );
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        if (ConfigFirebase.iosApiKey.isEmpty || ConfigFirebase.iosAppId.isEmpty) return null;
        return FirebaseOptions(
          apiKey: ConfigFirebase.iosApiKey,
          appId: ConfigFirebase.iosAppId,
          messagingSenderId: ConfigFirebase.senderId,
          projectId: ConfigFirebase.projectId,
          iosBundleId: ConfigFirebase.iosBundleId.isEmpty ? null : ConfigFirebase.iosBundleId,
        );
      default:
        return null; // Windows y Linux no tienen FCM: usan recordatorios locales.
    }
  }

  /// Inicializa firebase (operación de [PushFirebase]).
  static Future<bool> inicializarFirebase() async {
    final o = opciones;
    if (o == null) return false;
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: o);
    return true;
  }

  /// Prepara FCM. Devuelve false si falta la configuración (la app sigue sin push).
  Future<bool> inicializar() async {
    try {
      if (!await inicializarFirebase()) return false;
      if (!kIsWeb) FirebaseMessaging.onBackgroundMessage(manejarPushEnSegundoPlano);
      final fm = FirebaseMessaging.instance;
      // iOS: con la app abierta también se muestra el aviso.
      await fm.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      FirebaseMessaging.onMessage.listen((m) => _recibidos.add(_convertir(m)));
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _abiertos.add(_convertir(m)));
      fm.onTokenRefresh.listen((t) {
        _token = t;
        _tokens.add(t);
      });
      final inicial = await fm.getInitialMessage();
      if (inicial != null) {
        // Se emite después de que la app termine de arrancar.
        Timer(const Duration(milliseconds: 800), () => _abiertos.add(_convertir(inicial)));
      }
      _disponible = true;
    } catch (e) {
      debugPrint('Firebase Messaging no disponible: $e');
      _disponible = false;
    }
    return _disponible;
  }

  MensajePush _convertir(RemoteMessage m) => MensajePush.deDatos(
        m.data,
        titulo: m.notification?.title,
        mensaje: m.notification?.body,
      );

  @override
  bool get disponible => _disponible;

  @override
  String get plataforma {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.windows:
        return 'windows';
      default:
        return 'linux';
    }
  }

  @override
  Future<String?> registrar() async {
    if (!_disponible) return null;
    try {
      final permiso = await FirebaseMessaging.instance.requestPermission();
      if (permiso.authorizationStatus == AuthorizationStatus.denied) return null;
      _token = await FirebaseMessaging.instance.getToken(
        vapidKey: kIsWeb && ConfigFirebase.vapidKey.isNotEmpty ? ConfigFirebase.vapidKey : null,
      );
      return _token;
    } catch (e) {
      debugPrint('No se obtuvo el token de push: $e');
      return null;
    }
  }

  @override
  String? get token => _token;

  @override
  Stream<String> get tokensNuevos => _tokens.stream;

  @override
  Stream<MensajePush> get recibidos => _recibidos.stream;

  @override
  Stream<MensajePush> get abiertos => _abiertos.stream;
}
