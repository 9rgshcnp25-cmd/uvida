import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class AppointmentNotificationResult {
  final bool ok;
  final String message;
  const AppointmentNotificationResult({required this.ok, required this.message});
}

class AppointmentNotificationService {
  AppointmentNotificationService._();
  static final AppointmentNotificationService instance = AppointmentNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _available = false;

  bool get supportsReminders => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'appointment_reminders',
    'Recordatorios de citas',
    description: 'Avisos antes de citas médicas guardadas en UVIDA.',
    importance: Importance.max,
  );

  void _log(String message, [Object? error, StackTrace? stack]) {
    final line = StringBuffer(message);
    if (error != null) line.write(' | error=$error');
    if (stack != null) line.write('\n$stack');
    debugPrint(line.toString());
    try {
      final base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
      final dir = Directory('$base${Platform.pathSeparator}UVIDA${Platform.pathSeparator}logs');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final file = File('${dir.path}${Platform.pathSeparator}dart_startup.log');
      final ts = DateTime.now().toIso8601String();
      file.writeAsStringSync('[$ts] $line\n', mode: FileMode.append, flush: true);
    } catch (_) {}
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (!supportsReminders) {
      _log('AppointmentNotifications: disabled on this platform');
      return;
    }
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.UTC);
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
      final initResult = await _plugin.initialize(settings: initSettings);
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_channel);
      _available = initResult ?? true;
      _log('AppointmentNotifications: initialized result=$initResult available=$_available');
    } catch (error, stack) {
      _available = false;
      _log('AppointmentNotifications: init failed', error, stack);
    }
  }

  Future<bool> requestPermissions() async {
    if (!supportsReminders) return false;
    await initialize();
    if (!_available) return false;
    try {
      if (Platform.isAndroid) {
        final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        final enabled = await android?.areNotificationsEnabled();
        _log('AppointmentNotifications: areNotificationsEnabled=$enabled');
        if (enabled == true) return true;
        final granted = await android?.requestNotificationsPermission();
        _log('AppointmentNotifications: requestNotificationsPermission=$granted');
        if (granted == true) return true;
        if (granted == false) return false;
        final enabledAfter = await android?.areNotificationsEnabled();
        _log('AppointmentNotifications: areNotificationsEnabled(after null)=$enabledAfter');
        return enabledAfter == true;
      }
      if (Platform.isIOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        final granted = await ios?.requestPermissions(alert: true, badge: true, sound: true);
        _log('AppointmentNotifications: iOS requestPermissions=$granted');
        return granted == true;
      }
    } catch (error, stack) {
      _log('AppointmentNotifications: permission request failed', error, stack);
      return false;
    }
    return false;
  }

  Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    if (!Platform.isAndroid) return AndroidScheduleMode.exactAllowWhileIdle;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await android?.canScheduleExactNotifications();
      _log('AppointmentNotifications: canScheduleExactNotifications=$canExact');
      if (canExact == true || canExact == null) return AndroidScheduleMode.exactAllowWhileIdle;
      final req = await android?.requestExactAlarmsPermission();
      _log('AppointmentNotifications: requestExactAlarmsPermission=$req');
      final canExactAfter = await android?.canScheduleExactNotifications();
      _log('AppointmentNotifications: canScheduleExactNotifications(after request)=$canExactAfter');
      if (canExactAfter == true) return AndroidScheduleMode.exactAllowWhileIdle;
      return AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (error, stack) {
      _log('AppointmentNotifications: exact alarm check failed', error, stack);
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  int _stableId(String key) {
    const int fnvPrime = 0x01000193;
    int hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * fnvPrime) & 0x7fffffff;
    }
    final id = hash & 0x7fffffff;
    return id == 0 ? 1 : id;
  }

  int notificationIdFor(String citaId) => _stableId('cita#$citaId');

  Future<void> cancelForAppointment(String citaId) async {
    if (!_initialized) await initialize();
    if (!_available) return;
    try {
      await _plugin.cancel(id: notificationIdFor(citaId));
      _log('AppointmentNotifications: cancelled cita=$citaId');
    } catch (error, stack) {
      _log('AppointmentNotifications: cancel failed cita=$citaId', error, stack);
    }
  }

  Future<AppointmentNotificationResult> syncAppointment({
    required String id,
    required String titulo,
    required String lugar,
    required DateTime? fechaHora,
    required bool recordatorioActivo,
    required int minutosAntes,
    required String estado,
  }) async {
    if (!supportsReminders) {
      return const AppointmentNotificationResult(ok: true, message: 'Recordatorios no disponibles en esta plataforma.');
    }
    await initialize();
    if (!_available) {
      return const AppointmentNotificationResult(ok: false, message: 'Servicio de notificaciones no disponible.');
    }

    if (!recordatorioActivo || estado == 'cancelada' || estado == 'realizada') {
      await cancelForAppointment(id);
      return const AppointmentNotificationResult(ok: true, message: 'Recordatorio de cita desactivado.');
    }
    if (fechaHora == null) {
      _log('AppointmentNotifications: missing fechaHora cita=$id');
      return const AppointmentNotificationResult(ok: false, message: 'La cita necesita fecha y hora para recordatorio.');
    }
    final reminderAtLocal = fechaHora.subtract(Duration(minutes: minutosAntes));
    if (!reminderAtLocal.isAfter(DateTime.now())) {
      await cancelForAppointment(id);
      _log('AppointmentNotifications: reminder time already passed cita=$id reminderAt=$reminderAtLocal');
      return const AppointmentNotificationResult(ok: false, message: 'La hora del recordatorio ya pasó.');
    }

    final granted = await requestPermissions();
    if (!granted) {
      return const AppointmentNotificationResult(ok: false, message: 'Permiso de notificaciones no concedido.');
    }

    final scheduleMode = await _resolveAndroidScheduleMode();
    final notifId = notificationIdFor(id);
    final tzDate = tz.TZDateTime.from(reminderAtLocal.toUtc(), tz.UTC);
    final body = 'Cita: $titulo${lugar.isNotEmpty ? ' • Lugar: $lugar' : ''}';
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channel.id,
        _channel.name,
        channelDescription: _channel.description,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
      iOS: const DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true),
    );

    try {
      // Schedule first (same ID overwrites previous) to avoid losing a working reminder.
      await _plugin.zonedSchedule(
        id: notifId,
        title: 'Recordatorio de cita',
        body: body,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
      );
      final pending = await _plugin.pendingNotificationRequests();
      final exists = pending.any((p) => p.id == notifId);
      _log('AppointmentNotifications: scheduled cita=$id notifId=$notifId local=$reminderAtLocal tz=${tzDate.toIso8601String()} mode=$scheduleMode existsPending=$exists pendingTotal=${pending.length}');
      if (!exists) {
        return const AppointmentNotificationResult(ok: false, message: 'Se intentó programar, pero no aparece pendiente en el sistema.');
      }
      final mins = minutosAntes;
      final label = mins >= 1440 ? '${(mins / 1440).round()} día(s) antes' : mins >= 60 ? '${(mins / 60).round()} hora(s) antes' : '$mins min antes';
      return AppointmentNotificationResult(ok: true, message: 'Recordatorio de cita programado ($label).');
    } catch (error, stack) {
      _log('AppointmentNotifications: schedule failed cita=$id', error, stack);
      return const AppointmentNotificationResult(ok: false, message: 'No se pudo programar el recordatorio de la cita.');
    }
  }
}
