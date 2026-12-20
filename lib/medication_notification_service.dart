import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class MedicationNotificationResult {
  final bool ok;
  final String message;
  final int scheduledCount;
  final int pendingCount;
  final List<int> pendingIds;

  const MedicationNotificationResult({
    required this.ok,
    required this.message,
    required this.scheduledCount,
    required this.pendingCount,
    required this.pendingIds,
  });
}

class MedicationNotificationService {
  MedicationNotificationService._();
  static final MedicationNotificationService instance = MedicationNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _available = false;
  static const int _maxOccurrences = 21; // ~3 weeks of one-shot reminders

  bool get supportsReminders => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  bool get isAvailable => _available;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'medication_reminders',
    'Recordatorios de medicamentos',
    description: 'Avisos para tomar medicamentos a la hora indicada.',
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
      _log('Notifications: reminders disabled on this platform');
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
      _log('Notifications: initialized result=$initResult available=$_available');
    } catch (error, stack) {
      _available = false;
      _log('Notifications: init failed', error, stack);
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
        _log('Notifications: android areNotificationsEnabled=$enabled');
        if (enabled == true) return true;
        final granted = await android?.requestNotificationsPermission();
        _log('Notifications: android requestNotificationsPermission=$granted');
        if (granted == true) return true;
        if (granted == false) return false;
        // null = API/OS did not provide a definitive result; re-check actual state.
        final enabledAfter = await android?.areNotificationsEnabled();
        _log('Notifications: android areNotificationsEnabled(after null)=$enabledAfter');
        return enabledAfter == true;
      }
      if (Platform.isIOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        final granted = await ios?.requestPermissions(alert: true, badge: true, sound: true);
        _log('Notifications: iOS requestPermissions=$granted');
        if (granted == true) return true;
        if (granted == false) return false;
        return false;
      }
    } catch (error, stack) {
      _log('Notifications: permission request failed', error, stack);
      return false;
    }
    return false;
  }

  Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    if (!Platform.isAndroid) return AndroidScheduleMode.exactAllowWhileIdle;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await android?.canScheduleExactNotifications();
      _log('Notifications: canScheduleExactNotifications=$canExact');
      if (canExact == true || canExact == null) {
        // null = Android versions where this permission does not apply.
        return AndroidScheduleMode.exactAllowWhileIdle;
      }
      // On Android 12+/14+ exact alarm may be disabled in system settings.
      final req = await android?.requestExactAlarmsPermission();
      _log('Notifications: requestExactAlarmsPermission=$req');
      final canExactAfter = await android?.canScheduleExactNotifications();
      _log('Notifications: canScheduleExactNotifications(after request)=$canExactAfter');
      if (canExactAfter == true) return AndroidScheduleMode.exactAllowWhileIdle;
      _log('Notifications: falling back to inexactAllowWhileIdle (exact alarm not granted)');
      return AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (error, stack) {
      _log('Notifications: exact alarm check failed, falling back to inexact', error, stack);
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

  int _occurrenceId(String medicationId, int index) => _stableId('$medicationId#occ$index');

  List<int> _allOccurrenceIds(String medicationId) =>
      List<int>.generate(_maxOccurrences, (i) => _occurrenceId(medicationId, i));

  Future<void> cancelMedicationReminders(String medicationId) async {
    if (!_available && !_initialized) return;
    if (!_available) return;
    for (final id in _allOccurrenceIds(medicationId)) {
      try {
        await _plugin.cancel(id: id);
      } catch (_) {}
    }
    try {
      await _plugin.cancel(id: _stableId(medicationId));
    } catch (_) {}
  }

  Future<List<PendingNotificationRequest>> pendingReminders() async {
    await initialize();
    if (!_available) return <PendingNotificationRequest>[];
    try {
      return await _plugin.pendingNotificationRequests();
    } catch (error, stack) {
      _log('Notifications: pendingNotificationRequests failed', error, stack);
      return <PendingNotificationRequest>[];
    }
  }

  Future<MedicationNotificationResult> syncMedication({
    required String id,
    required String nombre,
    required String dosis,
    required String hora,
    required String horaRecordatorio,
    required bool recordatorioActivo,
    required List<int> diasSemana,
  }) async {
    if (!supportsReminders) {
      return const MedicationNotificationResult(ok: true, message: 'Recordatorios no disponibles en esta plataforma.', scheduledCount: 0, pendingCount: 0, pendingIds: <int>[]);
    }
    await initialize();
    if (!_available) {
      _log('Notifications: service unavailable for $id ($nombre)');
      return const MedicationNotificationResult(ok: false, message: 'El servicio de notificaciones no está disponible.', scheduledCount: 0, pendingCount: 0, pendingIds: <int>[]);
    }

    if (!recordatorioActivo) {
      await cancelMedicationReminders(id);
      final pending = await pendingReminders();
      _log('Notifications: disabled for $id ($nombre). pendingTotal=${pending.length}');
      return MedicationNotificationResult(ok: true, message: 'Recordatorio desactivado.', scheduledCount: 0, pendingCount: pending.length, pendingIds: pending.map((p) => p.id).toList());
    }

    final parsed = parseHora(horaRecordatorio.isNotEmpty ? horaRecordatorio : hora);
    if (parsed == null) {
      _log('Notifications: invalid time for $id ($nombre) hora="$hora" horaRecordatorio="$horaRecordatorio"');
      return const MedicationNotificationResult(ok: false, message: 'Hora de recordatorio inválida. Elija una hora válida.', scheduledCount: 0, pendingCount: 0, pendingIds: <int>[]);
    }

    final granted = await requestPermissions();
    if (!granted) {
      _log('Notifications: permission denied/unavailable for $id ($nombre)');
      return const MedicationNotificationResult(ok: false, message: 'Permiso de notificaciones no concedido.', scheduledCount: 0, pendingCount: 0, pendingIds: <int>[]);
    }

    final scheduleMode = await _resolveAndroidScheduleMode();
    _log('Notifications: scheduleMode=$scheduleMode for $id ($nombre)');

    final days = diasSemana.isEmpty ? <int>{1, 2, 3, 4, 5, 6, 7} : diasSemana.toSet().where((d) => d >= 1 && d <= 7).toSet();
    if (days.isEmpty) {
      await cancelMedicationReminders(id);
      return const MedicationNotificationResult(ok: false, message: 'Seleccione al menos un día.', scheduledCount: 0, pendingCount: 0, pendingIds: <int>[]);
    }

    final title = 'Medicamento: $nombre';
    final body = dosis.isNotEmpty
        ? 'Dosis: $dosis. Hora: ${formatHora(parsed.$1, parsed.$2)}'
        : 'Es hora de tomar su medicamento (${formatHora(parsed.$1, parsed.$2)}).';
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

    final nowLocal = DateTime.now();
    var scheduledLocal = DateTime(nowLocal.year, nowLocal.month, nowLocal.day, parsed.$1, parsed.$2);
    if (!scheduledLocal.isAfter(nowLocal)) {
      scheduledLocal = scheduledLocal.add(const Duration(days: 1));
    }

    final planned = <({int index, DateTime local, tz.TZDateTime tzDate})>[];
    var guard = 0;
    while (planned.length < _maxOccurrences && guard < 120) {
      guard++;
      if (days.contains(scheduledLocal.weekday)) {
        final tzDate = tz.TZDateTime.from(scheduledLocal.toUtc(), tz.UTC);
        planned.add((index: planned.length, local: scheduledLocal, tzDate: tzDate));
      }
      scheduledLocal = scheduledLocal.add(const Duration(days: 1));
    }

    final scheduledIds = <int>[];
    final errors = <String>[];
    for (final item in planned) {
      final notifId = _occurrenceId(id, item.index);
      try {
        await _plugin.zonedSchedule(
          id: notifId,
          title: title,
          body: body,
          scheduledDate: item.tzDate,
          notificationDetails: details,
          androidScheduleMode: scheduleMode,
        );
        scheduledIds.add(notifId);
        _log('Notifications: scheduled med=$id name="$nombre" notifId=$notifId local=${item.local.toIso8601String()} tz=${item.tzDate.toIso8601String()} tzName=${item.tzDate.location.name}');
      } catch (error, stack) {
        final msg = 'occ=${item.index} notifId=$notifId local=${item.local.toIso8601String()}: $error';
        errors.add(msg);
        _log('Notifications: schedule FAILED med=$id name="$nombre" $msg', error, stack);
      }
    }

    // Cancel only leftover occurrence slots (keeps existing scheduled IDs when they were overwritten).
    for (var i = scheduledIds.length; i < _maxOccurrences; i++) {
      try {
        await _plugin.cancel(id: _occurrenceId(id, i));
      } catch (_) {}
    }
    try {
      await _plugin.cancel(id: _stableId(id)); // legacy single-id
    } catch (_) {}

    final pending = await pendingReminders();
    final pendingIds = pending.map((p) => p.id).toSet();
    final missing = scheduledIds.where((id) => !pendingIds.contains(id)).toList();
    _log('Notifications: summary med=$id name="$nombre" scheduled=${scheduledIds.length} errors=${errors.length} missingPending=${missing.length} pendingTotal=${pending.length} pendingIds=${pending.map((p) => p.id).toList()}');

    if (errors.isNotEmpty || missing.isNotEmpty) {
      final reason = errors.isNotEmpty
          ? 'No se pudieron programar ${errors.length} recordatorio(s).'
          : 'Se programaron, pero ${missing.length} no aparecen como pendientes en el sistema.';
      return MedicationNotificationResult(ok: false, message: reason, scheduledCount: scheduledIds.length - missing.length, pendingCount: pending.length, pendingIds: pending.map((p) => p.id).toList());
    }

    final modeLabel = scheduleMode == AndroidScheduleMode.exactAllowWhileIdle ? 'exacto' : 'aproximado';
    final modeWarning = (Platform.isAndroid && scheduleMode != AndroidScheduleMode.exactAllowWhileIdle)
        ? ' AVISO: Android no permitió alarma exacta; active "Alarmas y recordatorios" para UVIDA en Ajustes del sistema.'
        : '';
    return MedicationNotificationResult(
      ok: scheduledIds.isNotEmpty && missing.isEmpty && errors.isEmpty,
      message: scheduledIds.isNotEmpty
          ? 'Recordatorio programado (${scheduledIds.length} avisos próximos, modo $modeLabel).$modeWarning'
          : 'No se programó ningún recordatorio.',
      scheduledCount: scheduledIds.length,
      pendingCount: pending.length,
      pendingIds: pending.map((p) => p.id).toList(),
    );
  }

  static (int, int)? parseHora(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    final match24 = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value);
    if (match24 != null) {
      final h = int.tryParse(match24.group(1)!);
      final m = int.tryParse(match24.group(2)!);
      if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
      return (h, m);
    }
    final matchAmPm = RegExp(r'^(\d{1,2}):(\d{2})\s*([AaPp]\.?\s*[Mm]\.?)$').firstMatch(value);
    if (matchAmPm != null) {
      var h = int.tryParse(matchAmPm.group(1)!);
      final m = int.tryParse(matchAmPm.group(2)!);
      final ap = matchAmPm.group(3)!.toLowerCase().replaceAll('.', '').replaceAll(' ', '');
      if (h == null || m == null || h < 1 || h > 12 || m < 0 || m > 59) return null;
      if (ap == 'pm' && h != 12) h += 12;
      if (ap == 'am' && h == 12) h = 0;
      return (h, m);
    }
    final loose = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(value);
    if (loose != null) {
      final h = int.tryParse(loose.group(1)!);
      final m = int.tryParse(loose.group(2)!);
      if (h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59) return (h, m);
    }
    return null;
  }

  static String formatHora(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

