import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../domain/services/notificador_dispositivo.dart';
import '../../domain/services/planificador_recordatorios.dart';

/// Recordatorios con flutter_local_notifications (Android, iOS, macOS, Linux, Windows).
/// Se programan con hora absoluta (UTC), así no dependen de la zona horaria ni del
/// horario de verano. En Android sobreviven al reinicio (ScheduledNotificationBootReceiver).
class NotificadorLocal implements NotificadorDispositivo {
  /// Crea [NotificadorLocal] con los datos indicados.
  NotificadorLocal({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _listo = false;
  bool _exactas = false;

  static const String _canalRecordatorios = 'medihora_recordatorios';
  static const String _canalAvisos = 'medihora_avisos';
  static const String _canalSilencioso = 'medihora_silencioso';

  @override
  bool get puedeProgramar => _listo && !kIsWeb;

  @override
  Future<void> inicializar({void Function(String? payload)? alTocar}) async {
    if (kIsWeb) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          macOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          linux: LinuxInitializationSettings(defaultActionName: 'Abrir MediHora'),
          windows: WindowsInitializationSettings(
            appName: 'MediHora',
            appUserModelId: 'Medihora.App.Recordatorios',
            guid: '5a1c3f2e-8b7d-4c6a-9e0f-1d2b3c4a5e6f',
          ),
        ),
        onDidReceiveNotificationResponse: (r) => alTocar?.call(r.payload),
      );
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        _canalRecordatorios,
        'Recordatorios de medicamentos',
        description: 'Avisos a la hora de cada toma y dosis pendientes.',
        importance: Importance.max,
      ));
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        _canalAvisos,
        'Avisos de MediHora',
        description: 'Logros, seguimiento y mensajes de la cuenta.',
        importance: Importance.high,
      ));
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        _canalSilencioso,
        'Recordatorios en horario de silencio',
        description: 'Llegan sin sonido durante tu horario de silencio.',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
      ));
      final inicial = await _plugin.getNotificationAppLaunchDetails();
      if (inicial?.didNotificationLaunchApp ?? false) {
        alTocar?.call(inicial?.notificationResponse?.payload);
      }
      _listo = true;
    } catch (e) {
      debugPrint('Notificaciones locales no disponibles: $e');
      _listo = false;
    }
  }

  @override
  Future<bool> pedirPermiso() async {
    if (!_listo) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final ok = await android.requestNotificationsPermission() ?? false;
      _exactas = await android.canScheduleExactNotifications() ?? false;
      if (!_exactas) {
        // Android 14+: se pide el permiso de alarmas exactas para avisar a la hora justa.
        await android.requestExactAlarmsPermission();
        _exactas = await android.canScheduleExactNotifications() ?? false;
      }
      return ok;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }
    final mac = _plugin.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>();
    if (mac != null) {
      return await mac.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }
    return true;
  }

  NotificationDetails _detalles({required bool recordatorio, bool silencioso = false, bool importante = false}) {
    final canal = silencioso ? _canalSilencioso : (recordatorio ? _canalRecordatorios : _canalAvisos);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        canal,
        silencioso
            ? 'Recordatorios en horario de silencio'
            : (recordatorio ? 'Recordatorios de medicamentos' : 'Avisos de MediHora'),
        importance: silencioso ? Importance.low : (recordatorio || importante ? Importance.max : Importance.high),
        priority: silencioso ? Priority.low : Priority.high,
        category: recordatorio ? AndroidNotificationCategory.reminder : AndroidNotificationCategory.message,
        // Privacidad: en la pantalla bloqueada solo se ve que hay un aviso de MediHora.
        visibility: NotificationVisibility.private,
        playSound: !silencioso,
        enableVibration: !silencioso,
        styleInformation: const BigTextStyleInformation(''),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentSound: !silencioso,
        interruptionLevel: recordatorio && !silencioso
            ? InterruptionLevel.timeSensitive
            : InterruptionLevel.active,
      ),
      macOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );
  }

  @override
  Future<void> programar(List<RecordatorioProgramado> lista) async {
    if (!puedeProgramar) return;
    final nuevos = {for (final r in lista) r.idNumerico: r};
    // Cancela los que ya no aplican (toma confirmada, horario editado, preferencia apagada).
    final pendientes = await _plugin.pendingNotificationRequests();
    for (final p in pendientes) {
      if (!nuevos.containsKey(p.id)) await _plugin.cancel(id: p.id);
    }
    final modo = _exactas ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final r in nuevos.values) {
      try {
        await _plugin.zonedSchedule(
          id: r.idNumerico,
          title: r.titulo,
          body: r.mensaje,
          scheduledDate: tz.TZDateTime.from(r.fecha.toUtc(), tz.UTC),
          notificationDetails: _detalles(recordatorio: true, silencioso: r.silencioso),
          androidScheduleMode: modo,
          payload: r.payload,
        );
      } catch (e) {
        debugPrint('No se pudo programar ${r.clave}: $e');
      }
    }
  }

  @override
  Future<void> mostrarAhora({
    required int id,
    required String titulo,
    required String mensaje,
    String? payload,
    bool importante = false,
  }) async {
    if (!_listo) return;
    await _plugin.show(
      id: id,
      title: titulo,
      body: mensaje,
      notificationDetails: _detalles(recordatorio: false, importante: importante),
      payload: payload,
    );
  }

  @override
  Future<void> cancelarTodo() async {
    if (_listo) await _plugin.cancelAll();
  }
}
