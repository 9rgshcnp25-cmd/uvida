import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart'; import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'firebase_options.dart';
import 'cloud_sync_service.dart';
import 'medication_notification_service.dart';
import 'appointment_notification_service.dart';

File? _dartLogFile;

void _logDart(String message, [Object? error, StackTrace? stack]) {
  try {
    final base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    final dir = Directory('$base${Platform.pathSeparator}UVIDA${Platform.pathSeparator}logs');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    _dartLogFile ??= File('${dir.path}${Platform.pathSeparator}dart_startup.log');
    final ts = DateTime.now().toIso8601String();
    final buffer = StringBuffer('[$ts] $message\n');
    if (error != null) buffer.writeln('ERROR: $error');
    if (stack != null) buffer.writeln(stack.toString());
    _dartLogFile!.writeAsStringSync(buffer.toString(), mode: FileMode.append, flush: true);
  } catch (_) {
    // Never crash because of logging.
  }
}

void logDart(String message, [Object? error, StackTrace? stack]) =>
    _logDart(message, error, stack);

void main() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    _logDart('Dart main started');

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      _logDart('FlutterError', details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      _logDart('PlatformDispatcher.onError', error, stack);
      return true;
    };

    _logDart('Loading theme');
    await cargarTemaUvida();
    _logDart('Theme loaded');

    _logDart('Initializing Firebase');
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    _logDart('Firebase initialized');

    _logDart('Calling runApp');
    runApp(PantallaLogin(app: UvidaApp()));
    _logDart('runApp returned');
  }, (error, stack) {
    _logDart('Uncaught zone error', error, stack);
  });
}

const String whatsappDonar = '50685788146';
const Color uvidaGreen = Color(0xFF00A651);
const Color uvidaBlue = Color(0xFF0066CC);
const Color bgColor = Color(0xFFF6F8F7);
final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
final ValueNotifier<int> temaUvidaNotifier = ValueNotifier(0);
const List<String> nombresTemasUvida = ['1 - Azul noche','2 - Negro elegante','3 - Blanco','4 - Azul real','5 - Vino','6 - Verde esmeralda','7 - Morado imperial','8 - Gris grafito','9 - Turquesa','10 - Cafe clasico','11 - Azul cielo','12 - Dorado elegante'];
const List<String> descTemasUvida = ['Fondo azul noche, Predeterminado','Fondo negro, Superficies grises','Fondo claro, Texto oscuro','Azul intenso, Acentos dorados','Vino, Acentos dorados','Verde profundo, Acentos esmeralda','Morado profundo, Acentos violeta','Gris grafito, Acentos ambar','Turquesa profundo, Acentos cian','Cafe calido, Acentos arena','Fondo claro, Acentos azul cielo','Negro profundo, Acentos oro'];
ThemeData temaUvida(int i) {
  Color bg; Color card; Color seed; Brightness b;
  switch(i){
    case 0: bg=const Color(0xFF0A1628); card=const Color(0xFF13294B); seed=const Color(0xFF1E3A5F); b=Brightness.dark; break;
    case 1: bg=Colors.black; card=const Color(0xFF0B3D91); seed=Colors.grey; b=Brightness.dark; break;
    case 2: bg=const Color(0xFFF6F8F7); card=Colors.white; seed=uvidaGreen; b=Brightness.light; break;
    case 3: bg=const Color(0xFF0B2A6B); card=const Color(0xFF123A8A); seed=const Color(0xFF0B2A6B); b=Brightness.dark; break;
    case 4: bg=const Color(0xFF4A0E18); card=const Color(0xFF5E1622); seed=const Color(0xFF4A0E18); b=Brightness.dark; break;
    case 5: bg=const Color(0xFF053B2A); card=const Color(0xFF0A4D36); seed=const Color(0xFF00A651); b=Brightness.dark; break;
    case 6: bg=const Color(0xFF2A0A4A); card=const Color(0xFF3A1363); seed=const Color(0xFF6A1B9A); b=Brightness.dark; break;
    case 7: bg=const Color(0xFF232323); card=const Color(0xFF333333); seed=Colors.grey; b=Brightness.dark; break;
    case 8: bg=const Color(0xFF033B3B); card=const Color(0xFF055050); seed=const Color(0xFF00BCD4); b=Brightness.dark; break;
    case 9: bg=const Color(0xFF2B1D14); card=const Color(0xFF3E2A1D); seed=const Color(0xFF6D4C41); b=Brightness.dark; break;
    case 10: bg=const Color(0xFFE3F2FD); card=Colors.white; seed=const Color(0xFF03A9F4); b=Brightness.light; break;
    case 11: bg=const Color(0xFF0A0A0A); card=const Color(0xFF0B3D91); seed=const Color(0xFFD4AF37); b=Brightness.dark; break;
    default: bg=const Color(0xFF0A1628); card=const Color(0xFF13294B); seed=const Color(0xFF1E3A5F); b=Brightness.dark; break;
  }
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: b);
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    scaffoldBackgroundColor: bg,
    cardColor: card,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(backgroundColor: bg, foregroundColor: b == Brightness.dark ? Colors.white : Colors.black, centerTitle: false),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: b == Brightness.dark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.03),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 2)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12))),
    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12))),
  );
}
Future<void> guardarTemaUvida(int v) async { temaUvidaNotifier.value=v; final p=await SharedPreferences.getInstance(); await p.setInt('tema_uvida', v); }
Future<void> cargarTemaUvida() async { final p=await SharedPreferences.getInstance(); temaUvidaNotifier.value=p.getInt('tema_uvida') ?? 0; }
void mostrarTemasUvida(BuildContext ctx) {
  showModalBottomSheet(context: ctx, isScrollControlled: true, builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [const Padding(padding: EdgeInsets.all(16), child: Text('Elige tu tema favorito. Se aplica al instante y se recuerda la proxima vez que abras UVIDA. Sin reiniciar.', style: TextStyle(fontWeight: FontWeight.bold))), Flexible(child: ListView.builder(shrinkWrap: true, itemCount: 12, itemBuilder: (_, i) => RadioListTile<int>(value: i, groupValue: temaUvidaNotifier.value, title: Text(nombresTemasUvida[i]), subtitle: Text(descTemasUvida[i]), onChanged: (v){ if(v!=null) guardarTemaUvida(v); Navigator.pop(c); }))), const SizedBox(height: 12)])));
}
void mostrarAcercaDeUvida(BuildContext ctx) {
  String sistema = 'Windows';
  if (Platform.isAndroid) { sistema = 'Android'; } else if (Platform.isIOS) { sistema = 'iOS'; } else if (Platform.isMacOS) { sistema = 'macOS'; } else if (Platform.isLinux) { sistema = 'Linux'; } else if (Platform.isWindows) { sistema = 'Windows'; }
  showDialog(context: ctx, builder: (d) => AlertDialog(
    backgroundColor: temaUvida(temaUvidaNotifier.value).cardColor,
    title: const Text('Acerca de...', style: TextStyle(color: Colors.white)),
    content: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('UVIDA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
      const SizedBox(height: 8),
      Text('Versión 2.0 para $sistema', style: const TextStyle(color: Colors.white)),
      const SizedBox(height: 14),
      const Text('Desarrollador: Pastor Uriel Campos', style: TextStyle(color: Colors.white)),
      const Text('País: La Fortuna, Costa Rica', style: TextStyle(color: Colors.white)),
      const Text('Correo: ucamposca@gmail.com', style: TextStyle(color: Colors.white)),
      GestureDetector(onTap: () => launchUrl(Uri.parse('https://ministeriodelreinodecristo.fwh.is/'), mode: LaunchMode.externalApplication), child: const Text('Página web: https://ministeriodelreinodecristo.fwh.is/', style: TextStyle(color: Colors.white, decoration: TextDecoration.underline))),
      const Text('Derechos de autor: © Pastor Uriel Campos', style: TextStyle(color: Colors.white)),
      const SizedBox(height: 14),
      const Text('UVIDA es una aplicación para ayudar a controlar su salud, medicamentos, dinero y compras.', style: TextStyle(color: Colors.white)),
      const SizedBox(height: 10),
      const Text('Queda prohibido modificar este programa sin la autorización del desarrollador.', style: TextStyle(color: Colors.white)),
    ])),
    actions: [
      TextButton(onPressed: ()=>Navigator.pop(d), child: const Text('Cerrar', style: TextStyle(color: Colors.white))),
      ElevatedButton(
        onPressed: () async {
          Navigator.pop(d);
          final uri = Uri.parse('https://wa.me/$whatsappDonar?text=${Uri.encodeComponent('Hola Pastor Uriel, quiero donar por SINPE para apoyar UVIDA')}');
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        },
        style: ElevatedButton.styleFrom(backgroundColor: Colors.black87, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
        child: const Text('Donar por SINPE'),
      ),
    ],
  ));
}

// ================= MODELOS =================
abstract interface class _UvidaRecord {
  String get id;
  set id(String value);
  Map<String, dynamic> toJson();
}

final Random _recordRandom = Random.secure();
String _newRecordId() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}_${_recordRandom.nextInt(0x7fffffff).toRadixString(36)}';

String _stableLegacyHash(String value) {
  const modulus = 0x100000000;
  var first = 0x811c9dc5;
  var second = 0x9e3779b9;
  for (final unit in value.codeUnits) {
    first = (first * 31 + unit) % modulus;
    second = (second * 33 + unit + (first & 0xff)) % modulus;
  }
  return '${first.toRadixString(16).padLeft(8, '0')}${second.toRadixString(16).padLeft(8, '0')}';
}

void _assignLegacyIds<T extends _UvidaRecord>(String collection, List<T> records) {
  final occurrences = <String, int>{};
  for (final record in records) {
    if (record.id.isNotEmpty) continue;
    final payload = Map<String, dynamic>.from(record.toJson())..remove('id');
    final canonical = jsonEncode(payload);
    final occurrence = occurrences.update(canonical, (count) => count + 1, ifAbsent: () => 0);
    record.id = 'legacy_${collection}_${_stableLegacyHash(canonical)}_$occurrence';
  }
}
List<Map<String, dynamic>> _legacyRootRows(Map<String, dynamic>? root, String field) {
  final raw = root?[field];
  if (raw == null) return <Map<String, dynamic>>[];
  dynamic decoded;
  try {
    decoded = raw is String ? jsonDecode(raw) : raw;
  } catch (error) {
    debugPrint('No se pudieron decodificar los datos antiguos de Firestore ($field): $error');
    return <Map<String, dynamic>>[];
  }
  if (decoded is! List) return <Map<String, dynamic>>[];
  final rows = <Map<String, dynamic>>[];
  for (final item in decoded) {
    if (item is! Map) continue;
    try {
      rows.add(Map<String, dynamic>.from(item));
    } catch (error) {
      debugPrint('Se omitió un registro antiguo inválido de $field: $error');
    }
  }
  return rows;
}
void _mergeLegacyRootRows<T extends _UvidaRecord>(List<T> local, Map<String, dynamic>? root, String field, String collection, T Function(Map<String, dynamic>) decode) {
  final remoteLegacy = _legacyRootRows(root, field).map(decode).toList();
  _assignLegacyIds(collection, remoteLegacy);
  final ids = local.map((record) => record.id).toSet();
  for (final record in remoteLegacy) {
    if (ids.add(record.id)) local.add(record);
  }
}
class Glicemia implements _UvidaRecord { @override String id; final String fecha; final String hora; final int valor; final String momento; Glicemia({ String? id, required this.fecha, required this.hora, required this.valor, required this.momento, }) : id = id ?? _newRecordId(); @override Map<String,dynamic> toJson() => {'id':id,'fecha':fecha,'hora':hora,'valor':valor,'momento':momento}; factory Glicemia.fromJson(Map<String,dynamic> j) => Glicemia(id: (j['id']??'').toString(), fecha: j['fecha']??'', hora: j['hora']??'', valor: (j['valor'] as num? ?? 0).toInt(), momento: j['momento']??''); }
class Presion implements _UvidaRecord { @override String id; final String fecha; final String hora; final int alta; final int baja; final int pulso; Presion({ String? id, required this.fecha, required this.hora, required this.alta, required this.baja, required this.pulso, }) : id = id ?? _newRecordId(); @override Map<String,dynamic> toJson() => {'id':id,'fecha':fecha,'hora':hora,'alta':alta,'baja':baja,'pulso':pulso}; factory Presion.fromJson(Map<String,dynamic> j) => Presion(id: (j['id']??'').toString(), fecha: j['fecha']??'', hora: j['hora']??'', alta: (j['alta'] as num? ?? 0).toInt(), baja: (j['baja'] as num? ?? 0).toInt(), pulso: (j['pulso'] as num? ?? 0).toInt()); }
class Medicamento implements _UvidaRecord {
  @override String id;
  String nombre;
  String dosis;
  String hora;
  String codigo;
  bool tomado;
  bool recordatorioActivo;
  String horaRecordatorio; // HH:mm 24h
  List<int> diasSemana; // 1=Lun ... 7=Dom

  Medicamento({
    String? id,
    required this.nombre,
    required this.dosis,
    required this.hora,
    this.codigo = '',
    this.tomado = false,
    this.recordatorioActivo = false,
    this.horaRecordatorio = '',
    List<int>? diasSemana,
  }) : id = id ?? _newRecordId(),
       diasSemana = (diasSemana == null || diasSemana.isEmpty) ? <int>[1, 2, 3, 4, 5, 6, 7] : List<int>.from(diasSemana);

  @override Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'dosis': dosis,
        'hora': hora,
        'codigo': codigo,
        'tomado': tomado,
        'recordatorioActivo': recordatorioActivo,
        'horaRecordatorio': horaRecordatorio,
        'diasSemana': diasSemana,
      };

  factory Medicamento.fromJson(Map<String, dynamic> j) {
    final rawDias = j['diasSemana'];
    final dias = rawDias is List
        ? rawDias.map((e) => (e as num?)?.toInt() ?? 0).where((d) => d >= 1 && d <= 7).toList()
        : <int>[1, 2, 3, 4, 5, 6, 7];
    return Medicamento(
      id: (j['id'] ?? '').toString(),
      nombre: j['nombre'] ?? '',
      dosis: j['dosis'] ?? '',
      hora: j['hora'] ?? '',
      codigo: j['codigo'] ?? '',
      tomado: j['tomado'] ?? false,
      recordatorioActivo: j['recordatorioActivo'] == true,
      horaRecordatorio: (j['horaRecordatorio'] ?? '').toString(),
      diasSemana: dias.isEmpty ? <int>[1, 2, 3, 4, 5, 6, 7] : dias,
    );
  }
}
class Movimiento implements _UvidaRecord {
  @override String id;
  String concepto;
  double monto;
  bool esIngreso;
  String fecha; // compat: puede ser dd/mm antiguo o dd/mm/yyyy
  String categoria;
  String nota;
  String fechaISO; // yyyy-mm-dd (vacío en registros antiguos sin año confirmado)

  Movimiento({
    String? id,
    required this.concepto,
    required this.monto,
    required this.esIngreso,
    required this.fecha,
    this.categoria = '',
    this.nota = '',
    this.fechaISO = '',
  }) : id = id ?? _newRecordId();

  @override Map<String, dynamic> toJson() => {
        'id': id,
        'concepto': concepto,
        'monto': monto,
        'esIngreso': esIngreso,
        'fecha': fecha,
        'categoria': categoria,
        'nota': nota,
        'fechaISO': fechaISO,
      };

  factory Movimiento.fromJson(Map<String, dynamic> j) => Movimiento(
        id: (j['id'] ?? '').toString(),
        concepto: (j['concepto'] ?? '').toString(),
        monto: (j['monto'] as num? ?? 0).toDouble(),
        esIngreso: j['esIngreso'] == true,
        fecha: (j['fecha'] ?? '').toString(),
        categoria: (j['categoria'] ?? '').toString(),
        nota: (j['nota'] ?? '').toString(),
        fechaISO: (j['fechaISO'] ?? '').toString(),
      );

  DateTime? get fechaDate {
    if (fechaISO.isNotEmpty) {
      final d = DateTime.tryParse(fechaISO);
      if (d != null) return DateTime(d.year, d.month, d.day);
    }
    // Compat dd/mm/yyyy si aparece
    final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(fecha.trim());
    if (m != null) {
      final day = int.tryParse(m.group(1)!);
      final month = int.tryParse(m.group(2)!);
      final year = int.tryParse(m.group(3)!);
      if (day != null && month != null && year != null) return DateTime(year, month, day);
    }
    return null; // dd/mm antiguo sin año: no inventar
  }
}
class Compra implements _UvidaRecord {
  @override String id;
  String nombre;
  String codigo;
  bool comprado;
  double cantidad;
  String unidad;
  double precio;
  String categoria;
  String nota;
  String fechaCreacion; // ISO
  String compradoEn; // ISO

  Compra({
    String? id,
    required this.nombre,
    this.codigo = '',
    this.comprado = false,
    this.cantidad = 1,
    this.unidad = '',
    this.precio = 0,
    this.categoria = '',
    this.nota = '',
    this.fechaCreacion = '',
    this.compradoEn = '',
  }) : id = id ?? _newRecordId();

  @override Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'codigo': codigo,
        'comprado': comprado,
        'cantidad': cantidad,
        'unidad': unidad,
        'precio': precio,
        'categoria': categoria,
        'nota': nota,
        'fechaCreacion': fechaCreacion,
        'compradoEn': compradoEn,
      };

  factory Compra.fromJson(Map<String, dynamic> j) => Compra(
        id: (j['id'] ?? '').toString(),
        nombre: j['nombre'] ?? '',
        codigo: j['codigo'] ?? '',
        comprado: j['comprado'] == true,
        cantidad: ((j['cantidad'] as num?)?.toDouble() ?? 1),
        unidad: (j['unidad'] ?? '').toString(),
        precio: ((j['precio'] as num?)?.toDouble() ?? 0),
        categoria: (j['categoria'] ?? '').toString(),
        nota: (j['nota'] ?? '').toString(),
        fechaCreacion: (j['fechaCreacion'] ?? '').toString(),
        compradoEn: (j['compradoEn'] ?? '').toString(),
      );

  double get totalEstimado => cantidad * precio;
}
class Cita implements _UvidaRecord {
  @override String id;
  String titulo;
  String fecha;
  String lugar;
  String tipoLugar;
  String doctor;
  String motivo;
  String fechaISO;
  String hora; // HH:mm 24h
  String especialidad;
  String estado; // pendiente | realizada | cancelada
  bool recordatorioActivo;
  int minutosAntes; // anticipación en minutos

  Cita({
    String? id,
    required this.titulo,
    required this.fecha,
    required this.lugar,
    required this.tipoLugar,
    this.doctor = '',
    this.motivo = '',
    this.fechaISO = '',
    this.hora = '',
    this.especialidad = '',
    this.estado = 'pendiente',
    this.recordatorioActivo = false,
    this.minutosAntes = 60,
  }) : id = id ?? _newRecordId();

  @override Map<String, dynamic> toJson() => {
        'id': id,
        'titulo': titulo,
        'fecha': fecha,
        'lugar': lugar,
        'tipoLugar': tipoLugar,
        'doctor': doctor,
        'motivo': motivo,
        'fechaISO': fechaISO,
        'hora': hora,
        'especialidad': especialidad,
        'estado': estado,
        'recordatorioActivo': recordatorioActivo,
        'minutosAntes': minutosAntes,
      };

  factory Cita.fromJson(Map<String, dynamic> j) {
    String tit = j['titulo'] ?? '';
    String doc = j['doctor'] ?? '';
    if (doc.isEmpty && tit.isNotEmpty) { doc = tit; }
    final estadoRaw = (j['estado'] ?? 'pendiente').toString();
    final estado = (estadoRaw == 'realizada' || estadoRaw == 'cancelada') ? estadoRaw : 'pendiente';
    return Cita(
      id: (j['id'] ?? '').toString(),
      titulo: tit,
      fecha: j['fecha'] ?? '',
      lugar: j['lugar'] ?? '',
      tipoLugar: j['tipoLugar'] ?? 'EBAIS',
      doctor: doc,
      motivo: j['motivo'] ?? '',
      fechaISO: j['fechaISO'] ?? '',
      hora: j['hora'] ?? '',
      especialidad: (j['especialidad'] ?? '').toString(),
      estado: estado,
      recordatorioActivo: j['recordatorioActivo'] == true,
      minutosAntes: ((j['minutosAntes'] as num?)?.toInt() ?? 60),
    );
  }

  String get tituloMostrar {
    final base = (doctor.isNotEmpty && motivo.isNotEmpty)
        ? 'Dr(a). $doctor - $motivo'
        : (doctor.isNotEmpty ? doctor : titulo);
    if (especialidad.isNotEmpty) return '$base ($especialidad)';
    return base;
  }

  String get fechaMostrar {
    if (fechaISO.isNotEmpty) {
      try {
        final d = DateTime.parse(fechaISO);
        final h = _horaAmPmDesde24(hora);
        return '${d.day}/${d.month}/${d.year}${h.isNotEmpty ? ' - $h' : ''}';
      } catch (_) {}
    }
    return fecha;
  }

  DateTime? get fechaHoraDateTime {
    if (fechaISO.isEmpty) return null;
    try {
      final d = DateTime.parse(fechaISO);
      int h = 9;
      int m = 0;
      if (hora.isNotEmpty) {
        final p = hora.split(':');
        h = int.tryParse(p[0]) ?? 9;
        m = p.length > 1 ? (int.tryParse(p[1]) ?? 0) : 0;
      }
      return DateTime(d.year, d.month, d.day, h, m);
    } catch (_) {
      return null;
    }
  }
}
String _dosDigitos(int n) { return n < 10 ? '0$n' : '$n'; }
String _formatoHoraAmPm(TimeOfDay t) {
  final hour12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  final mm = t.minute.toString().padLeft(2, '0');
  final suf = t.period == DayPeriod.am ? 'a. m.' : 'p. m.';
  return '$hour12:$mm $suf';
}
String _horaAmPmDesde24(String hhmm) {
  final p = MedicationNotificationService.parseHora(hhmm);
  if (p == null) return hhmm;
  return _formatoHoraAmPm(TimeOfDay(hour: p.$1, minute: p.$2));
}
String _formatoGoogle(DateTime inicio, DateTime fin) { return '${inicio.year}${_dosDigitos(inicio.month)}${_dosDigitos(inicio.day)}T${_dosDigitos(inicio.hour)}${_dosDigitos(inicio.minute)}00/${fin.year}${_dosDigitos(fin.month)}${_dosDigitos(fin.day)}T${_dosDigitos(fin.hour)}${_dosDigitos(fin.minute)}00'; }
Future<void> abrirCitaEnCalendario(Cita ct) async {
  String titulo = 'Cita UVIDA: ${ct.tituloMostrar} - ${ct.tipoLugar}';
  String detalle = 'Cita guardada en UVIDA.\nDoctor: ${ct.doctor.isNotEmpty ? ct.doctor : ct.titulo}\nMotivo: ${ct.motivo.isNotEmpty ? ct.motivo : 'Control'}\nLugar: ${ct.lugar}\nTipo: ${ct.tipoLugar}\nFecha en UVIDA: ${ct.fechaMostrar}';
  String url = 'https://calendar.google.com/calendar/r/eventedit?text=${Uri.encodeComponent(titulo)}&details=${Uri.encodeComponent(detalle)}&location=${Uri.encodeComponent(ct.lugar)}';
  if (ct.fechaISO.isNotEmpty) { try { final d = DateTime.parse(ct.fechaISO); int h = 9; int m = 0; if (ct.hora.isNotEmpty) { final partes = ct.hora.split(':'); h = int.tryParse(partes[0]) ?? 9; m = partes.length > 1 ? (int.tryParse(partes[1]) ?? 0) : 0; } final inicio = DateTime(d.year, d.month, d.day, h, m); final fin = inicio.add(const Duration(hours: 1)); url += '&dates=${_formatoGoogle(inicio, fin)}'; } catch (_) {} }
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

// ================= ESCANEAR =================
class ScanPage extends StatelessWidget { final String titulo; const ScanPage({super.key, required this.titulo}); @override Widget build(BuildContext context) { return Scaffold(appBar: AppBar(title: Text(titulo), backgroundColor: uvidaGreen, foregroundColor: Colors.white,), body: Stack(children: [ MobileScanner(onDetect: (capture) { final barcodes = capture.barcodes; if (barcodes.isNotEmpty) { final codigo = barcodes.first.rawValue; if (codigo != null && codigo.isNotEmpty) { Navigator.pop(context, codigo); } } },), Align(alignment: Alignment.center, child: Container(width: 280, height: 180, decoration: BoxDecoration(border: Border.all(color: Colors.green, width: 3), borderRadius: BorderRadius.circular(12),),),), const Align(alignment: Alignment.bottomCenter, child: Padding(padding: EdgeInsets.all(24), child: Text('Apunte la cámara al código de barras del producto', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, backgroundColor: Colors.black54,),),),), ],),); } }


// ================= APP PRINCIPAL =================

class UvidaApp extends StatefulWidget { const UvidaApp({super.key}); @override State<UvidaApp> createState() => _UvidaAppState(); }
class _UvidaAppState extends State<UvidaApp> {
  String nombre = "Bienvenido";
  String emergencia = "911";
  String correo = "";
  String? fotoPath;
  bool cargando = true;
  UvidaCloudSync? _cloudSync;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSubscription;

  String _profileKey(String uid, String field) => 'uvida_user_${uid}_profile_${field}';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    super.dispose();
  }

  Future<void> _guardarPerfil(String field, String value) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey(uid, field), value);
    try {
      await _cloudSync?.saveProfile(<String, dynamic>{field: value});
    } catch (error) {
      debugPrint('No se pudo sincronizar el perfil: $error');
    }
  }

  static const int _fotoMaxBytes = 200 * 1024; // binario antes de Base64
  static const int _fotoMaxBase64 = 280 * 1024; // margen seguro < 1MiB doc
  static const int _fotoMaxLado = 256;

  String _fotoVersionKey(String uid) => 'uvida_user_${uid}_profile_fotoVersion';
  String _fotoUpdatedAtKey(String uid) => 'uvida_user_${uid}_profile_fotoUpdatedAtMs';
  String _fotoHashKey(String uid) => 'uvida_user_${uid}_profile_fotoHash';

  Future<File> _fotoLocalFile(String uid) async {
    final dir = await getApplicationDocumentsDirectory();
    final fotoDir = Directory('${dir.path}${Platform.pathSeparator}uvida_profile_photos');
    if (!await fotoDir.exists()) await fotoDir.create(recursive: true);
    return File('${fotoDir.path}${Platform.pathSeparator}$uid.jpg');
  }

  String _fotoHash(String base64) => '${base64.length}:${base64.hashCode}';

  Future<Uint8List?> _comprimirFotoBytes(String sourcePath) async {
    final bytes = await File(sourcePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final oriented = img.bakeOrientation(decoded);
    var resized = oriented;
    if (oriented.width > _fotoMaxLado || oriented.height > _fotoMaxLado) {
      resized = img.copyResize(
        oriented,
        width: oriented.width >= oriented.height ? _fotoMaxLado : null,
        height: oriented.height > oriented.width ? _fotoMaxLado : null,
        maintainAspect: true,
        interpolation: img.Interpolation.average,
      );
    }
    for (final quality in <int>[75, 65, 55, 45, 35, 25]) {
      final jpg = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
      if (jpg.lengthInBytes <= _fotoMaxBytes) return jpg;
    }
    // último intento más pequeño
    final small = img.copyResize(resized, width: 160, maintainAspect: true, interpolation: img.Interpolation.average);
    final jpg = Uint8List.fromList(img.encodeJpg(small, quality: 35));
    return jpg.lengthInBytes <= _fotoMaxBytes ? jpg : null;
  }

  Future<void> _aplicarFotoLocal(String uid, String? path) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _profileKey(uid, 'fotoPath');
    if (path == null || path.isEmpty) {
      await prefs.remove(key);
      if (prefs.getString('_uvida_legacy_owner_uid') == uid) await prefs.remove('foto_perfil');
    } else {
      await prefs.setString(key, path);
    }
    if (!mounted) return;
    setState(() => fotoPath = path);
  }

  Future<void> _syncFotoRemota(String uid, Map<String, dynamic> data) async {
    if (!data.containsKey('fotoBase64') && !data.containsKey('fotoVersion') && !data.containsKey('fotoUpdatedAtMs')) {
      // Perfil antiguo sin campos de foto: si hay foto local válida del mismo UID y nunca se sincronizó, subir una vez.
      final prefs = await SharedPreferences.getInstance();
      var localPath = prefs.getString(_profileKey(uid, 'fotoPath'));
      final legacyOwner = prefs.getString('_uvida_legacy_owner_uid');
      if ((localPath == null || localPath.isEmpty) && (legacyOwner == null || legacyOwner == uid)) {
        localPath = prefs.getString('foto_perfil');
        if (localPath != null && localPath.isNotEmpty) {
          await prefs.setString(_profileKey(uid, 'fotoPath'), localPath);
        }
      }
      final localHash = prefs.getString(_fotoHashKey(uid));
      if (localPath != null && localPath.isNotEmpty && (localHash == null || localHash.isEmpty)) {
        final f = File(localPath);
        if (await f.exists()) {
          try {
            final compressed = await _comprimirFotoBytes(localPath);
            if (compressed != null) {
              final b64 = base64Encode(compressed);
              if (b64.length <= _fotoMaxBase64) {
                final nextVersion = (prefs.getInt(_fotoVersionKey(uid)) ?? 0) + 1;
                final nowMs = DateTime.now().millisecondsSinceEpoch;
                final hash = _fotoHash(b64);
                final out = await _fotoLocalFile(uid);
                await out.writeAsBytes(compressed, flush: true);
                await prefs.setString(_profileKey(uid, 'fotoPath'), out.path);
                await _cloudSync?.saveProfile(<String, dynamic>{
                  'fotoBase64': b64,
                  'fotoMime': 'image/jpeg',
                  'fotoVersion': nextVersion,
                  'fotoUpdatedAtMs': nowMs,
                });
                await prefs.setInt(_fotoVersionKey(uid), nextVersion);
                await prefs.setInt(_fotoUpdatedAtKey(uid), nowMs);
                await prefs.setString(_fotoHashKey(uid), hash);
                await _aplicarFotoLocal(uid, out.path);
                _logDart('UvidaApp foto local migrada/sincronizada uid=$uid');
              }
            }
          } catch (error, st) {
            _logDart('No se pudo migrar foto local a sync', error, st);
          }
        }
      }
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final remoteBase64 = data['fotoBase64'];
    final remoteVersion = (data['fotoVersion'] as num?)?.toInt() ?? 0;
    final remoteUpdatedAtMs = (data['fotoUpdatedAtMs'] as num?)?.toInt() ?? 0;
    final localVersion = prefs.getInt(_fotoVersionKey(uid)) ?? 0;
    final localUpdatedAtMs = prefs.getInt(_fotoUpdatedAtKey(uid)) ?? 0;
    final localHash = prefs.getString(_fotoHashKey(uid)) ?? '';

    // No sobrescribir estado local más reciente/desconocido.
    if (remoteUpdatedAtMs < localUpdatedAtMs) return;
    if (remoteUpdatedAtMs == localUpdatedAtMs && remoteVersion < localVersion) return;

    if (remoteBase64 is! String || remoteBase64.isEmpty) {
      // Eliminación explícita remota
      final hasLocal = (prefs.getString(_profileKey(uid, 'fotoPath')) ?? '').isNotEmpty;
      final explicitDelete = remoteVersion > 0 || remoteUpdatedAtMs > 0 || data.containsKey('fotoBase64');
      if (explicitDelete && hasLocal) {
        try {
          final file = await _fotoLocalFile(uid);
          if (await file.exists()) await file.delete();
        } catch (_) {}
        await prefs.setInt(_fotoVersionKey(uid), remoteVersion);
        await prefs.setInt(_fotoUpdatedAtKey(uid), remoteUpdatedAtMs);
        await prefs.remove(_fotoHashKey(uid));
        await _aplicarFotoLocal(uid, null);
      } else {
        // nada que aplicar
        await prefs.setInt(_fotoVersionKey(uid), remoteVersion);
        await prefs.setInt(_fotoUpdatedAtKey(uid), remoteUpdatedAtMs);
      }
      return;
    }

    if (remoteBase64.length > _fotoMaxBase64) return;
    final remoteHash = _fotoHash(remoteBase64);
    if (remoteHash == localHash && (prefs.getString(_profileKey(uid, 'fotoPath')) ?? '').isNotEmpty) {
      await prefs.setInt(_fotoVersionKey(uid), remoteVersion);
      await prefs.setInt(_fotoUpdatedAtKey(uid), remoteUpdatedAtMs);
      return;
    }

    try {
      final bytes = base64Decode(remoteBase64);
      final file = await _fotoLocalFile(uid);
      await file.writeAsBytes(bytes, flush: true);
      await prefs.setInt(_fotoVersionKey(uid), remoteVersion);
      await prefs.setInt(_fotoUpdatedAtKey(uid), remoteUpdatedAtMs);
      await prefs.setString(_fotoHashKey(uid), remoteHash);
      await _aplicarFotoLocal(uid, file.path);
      _logDart('UvidaApp foto remota aplicada uid=$uid bytes=${bytes.length} version=$remoteVersion');
    } catch (error, st) {
      _logDart('No se pudo aplicar foto remota', error, st);
    }
  }

  Future<void> _cargar() async {
    _logDart('UvidaApp._cargar started');
    final prefs = await SharedPreferences.getInstance();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    _logDart('UvidaApp._cargar uid=${uid ?? "null"}');
    if (uid != null) _cloudSync = UvidaCloudSync(uid);
    final legacyOwner = prefs.getString('_uvida_legacy_owner_uid');
    final canUseLegacy = uid != null && (legacyOwner == null || legacyOwner == uid);
    if (uid != null && legacyOwner == null) {
      await prefs.setString('_uvida_legacy_owner_uid', uid);
    }
    String localValue(String field, String legacyKey, String fallback) {
      final scoped = uid == null ? null : prefs.getString(_profileKey(uid, field));
      return scoped ?? (canUseLegacy ? prefs.getString(legacyKey) : null) ?? fallback;
    }

    final localNombre = localValue('nombre', 'nombre_usuario', 'Bienvenido');
    final localEmergencia = localValue('emergencia', 'numero_emergencia', '911');
    final localCorreo = localValue('correo', 'correo_usuario', '');
    final localFoto = uid == null ? null : prefs.getString(_profileKey(uid, 'fotoPath'));
    var localFotoPath = localFoto ?? (canUseLegacy ? prefs.getString('foto_perfil') : null);
    if (localFotoPath != null && localFotoPath.isNotEmpty) {
      final f = File(localFotoPath);
      if (!f.existsSync()) localFotoPath = null;
    }
    if (uid != null) {
      await prefs.setString(_profileKey(uid, 'nombre'), localNombre);
      await prefs.setString(_profileKey(uid, 'emergencia'), localEmergencia);
      await prefs.setString(_profileKey(uid, 'correo'), localCorreo);
      // Normaliza foto legacy -> clave por UID para permitir migración/sync.
      if ((localFoto == null || localFoto.isEmpty) && localFotoPath != null && localFotoPath.isNotEmpty) {
        await prefs.setString(_profileKey(uid, 'fotoPath'), localFotoPath);
      }
    }
    if (!mounted) return;
    setState(() {
      nombre = localNombre;
      emergencia = localEmergencia;
      correo = localCorreo;
      fotoPath = localFotoPath;
      cargando = false;
    });

    if (uid == null) return;

    // Defer cloud profile sync slightly to avoid racing with MainScreen's
    // Firestore migration/listener setup on Windows desktop.
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    try {
      _logDart('UvidaApp._cargar seedProfileIfMissing');
      await _cloudSync!.seedProfileIfMissing(<String, dynamic>{
        'nombre': localNombre,
        'emergencia': localEmergencia,
        'correo': localCorreo,
      });
      _logDart('UvidaApp._cargar seedProfileIfMissing ok');
    } catch (error, st) {
      _logDart('No se pudo inicializar el perfil remoto', error, st);
    }
    _logDart('UvidaApp._cargar subscribing profile');
    _profileSubscription = _cloudSync!.watchProfile().listen((snapshot) async {
      _logDart('UvidaApp profile snapshot received');
      final data = snapshot.data();
      if (data == null) return;
      final remoteNombre = (data['nombre'] ?? 'Bienvenido').toString();
      final remoteEmergencia = (data['emergencia'] ?? '911').toString();
      final remoteCorreo = (data['correo'] ?? '').toString();
      final currentPrefs = await SharedPreferences.getInstance();
      await currentPrefs.setString(_profileKey(uid, 'nombre'), remoteNombre);
      await currentPrefs.setString(_profileKey(uid, 'emergencia'), remoteEmergencia);
      await currentPrefs.setString(_profileKey(uid, 'correo'), remoteCorreo);
      if (!mounted) return;
      setState(() {
        nombre = remoteNombre;
        emergencia = remoteEmergencia;
        correo = remoteCorreo;
      });
      await _syncFotoRemota(uid, data);
    }, onError: (Object error, StackTrace st) {
      _logDart('Error escuchando el perfil de Firestore', error, st);
    });
    _logDart('UvidaApp._cargar done');
  }

  Future<void> _preguntarNombre() async {
    final ctx = navKey.currentContext;
    if (ctx == null) return;
    final ctrl = TextEditingController(text: nombre == "Bienvenido" ? "" : nombre);
    final nuevo = await showDialog<String>(context: ctx, builder: (d) => AlertDialog(
      title: const Text('Cambiar mi nombre'),
      content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Tu nombre', border: OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')),
        ElevatedButton(onPressed: () { if (ctrl.text.trim().isNotEmpty) Navigator.pop(d, ctrl.text.trim()); }, style: ElevatedButton.styleFrom(backgroundColor: uvidaGreen, foregroundColor: Colors.white), child: const Text('Guardar')),
      ],
    ));
    if (nuevo != null && nuevo.isNotEmpty) {
      await _guardarPerfil('nombre', nuevo);
      if (mounted) setState(() => nombre = nuevo);
    }
  }

  Future<void> _cambiarEmergencia() async {
    final ctx = navKey.currentContext;
    if (ctx == null) return;
    final ctrl = TextEditingController(text: emergencia);
    final nuevo = await showDialog<String>(context: ctx, builder: (d) => AlertDialog(
      title: const Text('Número de Emergencia'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Número', border: OutlineInputBorder())),
      actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')), ElevatedButton(onPressed: () => Navigator.pop(d, ctrl.text.trim()), child: const Text('Guardar'))],
    ));
    if (nuevo != null && nuevo.isNotEmpty) {
      await _guardarPerfil('emergencia', nuevo);
      if (mounted) setState(() => emergencia = nuevo);
    }
  }

  Future<void> _cambiarCorreo() async {
    final ctx = navKey.currentContext;
    if (ctx == null) return;
    final tema = temaUvida(temaUvidaNotifier.value);
    final ctrl = TextEditingController(text: correo);
    final nuevo = await showDialog<String>(context: ctx, builder: (d) => AlertDialog(
      backgroundColor: tema.cardColor,
      title: const Text("Mi correo", style: TextStyle(color: Colors.white)),
      content: TextField(controller: ctrl, keyboardType: TextInputType.emailAddress, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Tu correo", labelStyle: TextStyle(color: Colors.white70), enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white54)), focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white)))),
      actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text("Cancelar", style: TextStyle(color: Colors.white))), ElevatedButton(onPressed: () => Navigator.pop(d, ctrl.text.trim()), child: const Text("Guardar"))],
    ));
    if (nuevo != null) {
      await _guardarPerfil('correo', nuevo);
      if (mounted) setState(() => correo = nuevo);
    }
  }

  Future<void> _cambiarFoto() async {
    final ctx = navKey.currentContext;
    if (ctx == null) return;
    final opcion = await showModalBottomSheet<String>(context: ctx, builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Tomar foto con cámara'), onTap: () => Navigator.pop(c, 'camara')),
      ListTile(leading: const Icon(Icons.photo_library), title: const Text('Elegir de galería'), onTap: () => Navigator.pop(c, 'galeria')),
      if (fotoPath != null) ListTile(leading: const Icon(Icons.delete, color: Colors.red), title: const Text('Quitar foto', style: TextStyle(color: Colors.red)), onTap: () => Navigator.pop(c, 'quitar')),
    ])));
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final prefs = await SharedPreferences.getInstance();
    final photoKey = uid == null ? 'foto_perfil' : _profileKey(uid, 'fotoPath');

    if (opcion == 'quitar') {
      try {
        if (uid != null) {
          final file = await _fotoLocalFile(uid);
          if (await file.exists()) await file.delete();
        }
      } catch (_) {}
      await prefs.remove(photoKey);
      if (uid != null) {
        if (prefs.getString('_uvida_legacy_owner_uid') == uid) await prefs.remove('foto_perfil');
        final nextVersion = (prefs.getInt(_fotoVersionKey(uid)) ?? 0) + 1;
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        await prefs.setInt(_fotoVersionKey(uid), nextVersion);
        await prefs.setInt(_fotoUpdatedAtKey(uid), nowMs);
        await prefs.remove(_fotoHashKey(uid));
        try {
          await _cloudSync?.saveProfile(<String, dynamic>{
            'fotoBase64': null,
            'fotoMime': null,
            'fotoVersion': nextVersion,
            'fotoUpdatedAtMs': nowMs,
          });
          _logDart('UvidaApp foto eliminada y sincronizada uid=$uid');
        } catch (error, st) {
          _logDart('No se pudo sincronizar eliminación de foto', error, st);
        }
      }
      if (mounted) setState(() => fotoPath = null);
      return;
    }

    if (opcion == 'camara' || opcion == 'galeria') {
      final picker = ImagePicker();
      final XFile? imgFile = await picker.pickImage(source: opcion == 'camara' ? ImageSource.camera : ImageSource.gallery, imageQuality: 85);
      if (imgFile == null) return;
      try {
        final compressed = await _comprimirFotoBytes(imgFile.path);
        if (compressed == null) {
          if (ctx.mounted) {
            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('La foto es demasiado grande para sincronizarla gratis. Intente con otra imagen.')));
          }
          return;
        }
        final b64 = base64Encode(compressed);
        if (b64.length > _fotoMaxBase64) {
          if (ctx.mounted) {
            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('La foto quedó demasiado grande para sincronizarla. Intente con otra imagen.')));
          }
          return;
        }
        String localPath = imgFile.path;
        if (uid != null) {
          final file = await _fotoLocalFile(uid);
          await file.writeAsBytes(compressed, flush: true);
          localPath = file.path;
          await prefs.setString(photoKey, localPath);
          final nextVersion = (prefs.getInt(_fotoVersionKey(uid)) ?? 0) + 1;
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          final hash = _fotoHash(b64);
          if (mounted) setState(() => fotoPath = localPath);
          try {
            await _cloudSync?.saveProfile(<String, dynamic>{
              'fotoBase64': b64,
              'fotoMime': 'image/jpeg',
              'fotoVersion': nextVersion,
              'fotoUpdatedAtMs': nowMs,
            });
            await prefs.setInt(_fotoVersionKey(uid), nextVersion);
            await prefs.setInt(_fotoUpdatedAtKey(uid), nowMs);
            await prefs.setString(_fotoHashKey(uid), hash);
            _logDart('UvidaApp foto sincronizada uid=$uid bytes=${compressed.length} base64=${b64.length} version=$nextVersion');
          } catch (error, st) {
            _logDart('No se pudo sincronizar foto (queda local)', error, st);
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Foto guardada en este dispositivo. Se sincronizará cuando haya conexión.')));
            }
          }
        } else {
          await prefs.setString(photoKey, localPath);
          if (mounted) setState(() => fotoPath = localPath);
        }
      } catch (error, st) {
        _logDart('Error al procesar foto de perfil', error, st);
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('No se pudo procesar la foto.')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (cargando) return const MaterialApp(home: Scaffold(body: Center(child: CircularProgressIndicator())));
    return ValueListenableBuilder<int>(valueListenable: temaUvidaNotifier, builder: (_, temaIdx, __) => MaterialApp(
      navigatorKey: navKey,
      debugShowCheckedModeBanner: false,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      title: 'UVIDA',
      theme: temaUvida(temaIdx),
      home: MainScreen(nombre: nombre, emergencia: emergencia, correo: correo, onCambiarCorreo: _cambiarCorreo, fotoPath: fotoPath, onEditarNombre: _preguntarNombre, onCambiarEmergencia: _cambiarEmergencia, onCambiarFoto: _cambiarFoto),
    ));
  }
}
// ================= PANTALLA PRINCIPAL =================
class MainScreen extends StatefulWidget { final String nombre; final String emergencia; final String correo; final String? fotoPath; final VoidCallback onEditarNombre; final VoidCallback onCambiarEmergencia; final VoidCallback onCambiarFoto; final VoidCallback onCambiarCorreo; const MainScreen({super.key, required this.nombre, required this.emergencia, required this.correo, required this.fotoPath, required this.onEditarNombre, required this.onCambiarEmergencia, required this.onCambiarFoto, required this.onCambiarCorreo,}); @override State<MainScreen> createState() => _MainScreenState(); }
class _MainScreenState extends State<MainScreen> {
  int _index = 0;
  final List<Glicemia> glicemias = [];
  final List<Presion> presiones = [];
  final List<Medicamento> medicamentos = [];
  final List<Movimiento> movimientos = [];
  final List<Compra> compras = [];
  final List<Cita> citas = [];
  List<bool> insulinaHoy = [false, false, false, false, false];
  final ScrollController _scroll = ScrollController();
  final List<StreamSubscription<dynamic>> _syncSubscriptions = [];
  UvidaCloudSync? _cloudSync;
  String? _installationId;
  bool _migrationCompleted = false;
  Future<bool>? _migrationFuture;
  bool _hasStoredInsulina = false;
  String _lastMedReminderSignature = '';
  Set<String> _lastMedReminderIds = <String>{};
  String _lastCitaReminderSignature = '';
  Set<String> _lastCitaReminderIds = <String>{};

  void _irA(int i) => setState(() => _index = i);

  String _medReminderSignature(List<Medicamento> meds) {
    return meds
        .map((m) => '${m.id}|${m.recordatorioActivo ? 1 : 0}|${m.horaRecordatorio}|${m.hora}|${m.dosis}|${m.nombre}|${m.diasSemana.join(",")}')
        .join(';;');
  }

  Future<void> _syncMedicationReminders({bool force = false}) async {
    final signature = _medReminderSignature(medicamentos);
    final currentIds = medicamentos.map((m) => m.id).toSet();
    final removedIds = _lastMedReminderIds.difference(currentIds);
    if (!force && signature == _lastMedReminderSignature && removedIds.isEmpty) return;
    _lastMedReminderSignature = signature;
    _lastMedReminderIds = currentIds;
    try {
      for (final removed in removedIds) {
        await MedicationNotificationService.instance.cancelMedicationReminders(removed);
      }
      for (final med in medicamentos) {
        await MedicationNotificationService.instance.syncMedication(
          id: med.id,
          nombre: med.nombre,
          dosis: med.dosis,
          hora: med.hora,
          horaRecordatorio: med.horaRecordatorio,
          recordatorioActivo: med.recordatorioActivo,
          diasSemana: med.diasSemana,
        );
      }
    } catch (error, st) {
      _logDart('No se pudieron sincronizar recordatorios de medicamentos', error, st);
    }
  }

  String _citaReminderSignature(List<Cita> items) {
    return items
        .map((c) => '${c.id}|${c.recordatorioActivo ? 1 : 0}|${c.fechaISO}|${c.hora}|${c.minutosAntes}|${c.estado}|${c.titulo}|${c.lugar}')
        .join(';;');
  }

  Future<void> _syncAppointmentReminders({bool force = false}) async {
    final signature = _citaReminderSignature(citas);
    final currentIds = citas.map((c) => c.id).toSet();
    final removedIds = _lastCitaReminderIds.difference(currentIds);
    if (!force && signature == _lastCitaReminderSignature && removedIds.isEmpty) return;
    _lastCitaReminderSignature = signature;
    _lastCitaReminderIds = currentIds;
    try {
      for (final removed in removedIds) {
        await AppointmentNotificationService.instance.cancelForAppointment(removed);
      }
      for (final cita in citas) {
        await AppointmentNotificationService.instance.syncAppointment(
          id: cita.id,
          titulo: cita.tituloMostrar,
          lugar: cita.lugar,
          fechaHora: cita.fechaHoraDateTime,
          recordatorioActivo: cita.recordatorioActivo,
          minutosAntes: cita.minutosAntes,
          estado: cita.estado,
        );
      }
    } catch (error, st) {
      _logDart('No se pudieron sincronizar recordatorios de citas', error, st);
    }
  }
  double get saldo {
    double total = 0;
    for (final movimiento in movimientos) {
      total += movimiento.esIngreso ? movimiento.monto : -movimiento.monto;
    }
    return total;
  }

  String _dataKey(String uid, String key) => 'uvida_user_${uid}_$key';
  Future<bool> _ensureLegacyMigration() async {
    if (_migrationCompleted) return false;
    final existing = _migrationFuture;
    if (existing != null) return existing;
    final operation = _migrateCurrentLocalData();
    _migrationFuture = operation;
    try {
      final imported = await operation;
      _migrationCompleted = true;
      return imported;
    } finally {
      _migrationFuture = null;
    }
  }

  Future<bool> _migrateCurrentLocalData() async {
    final sync = _cloudSync;
    final installationId = _installationId;
    if (sync == null || installationId == null) return false;
    if (await sync.hasLegacyMigrationCompleted(installationId)) return false;

    // Preserve the previous Firestore document schema before deleting its arrays.
    final oldRoot = await sync.readLegacyRootData();
    _mergeLegacyRootRows(glicemias, oldRoot, 'glicemias', 'glicemias', Glicemia.fromJson);
    _mergeLegacyRootRows(presiones, oldRoot, 'presiones', 'presiones', Presion.fromJson);
    _mergeLegacyRootRows(medicamentos, oldRoot, 'medicamentos', 'medicamentos', Medicamento.fromJson);
    _mergeLegacyRootRows(movimientos, oldRoot, 'movimientos', 'movimientos', Movimiento.fromJson);
    _mergeLegacyRootRows(compras, oldRoot, 'compras', 'compras', Compra.fromJson);
    _mergeLegacyRootRows(citas, oldRoot, 'citas', 'citas', Cita.fromJson);
    if (!_hasStoredInsulina && insulinaHoy.every((value) => !value) && oldRoot?['insulina'] is String) {
      try {
        final oldInsulina = jsonDecode(oldRoot!['insulina'] as String) as List;
        if (oldInsulina.length == 5) insulinaHoy = oldInsulina.map((value) => value == true).toList();
      } catch (error) {
        debugPrint('No se pudieron leer las marcas antiguas de insulina: $error');
      }
    }
    if (mounted) setState(() {});
    await _guardarTodo();

    final prefs = await SharedPreferences.getInstance();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    return sync.migrateLegacyData(
      installationId: installationId,
      records: <String, List<Map<String, dynamic>>>{
        'glicemias': glicemias.map((record) => record.toJson()).toList(),
        'presiones': presiones.map((record) => record.toJson()).toList(),
        'medicamentos': medicamentos.map((record) => record.toJson()).toList(),
        'movimientos': movimientos.map((record) => record.toJson()).toList(),
        'compras': compras.map((record) => record.toJson()).toList(),
        'citas': citas.map((record) => record.toJson()).toList(),
        'insulina': <Map<String, dynamic>>[{'id': 'hoy', 'marcas': List<bool>.from(insulinaHoy)}],
      },
      profile: <String, dynamic>{
        'nombre': prefs.getString('uvida_user_${uid}_profile_nombre') ?? 'Bienvenido',
        'emergencia': prefs.getString('uvida_user_${uid}_profile_emergencia') ?? '911',
        'correo': prefs.getString('uvida_user_${uid}_profile_correo') ?? '',
      },
    );
  }
  @override
  void initState() {
    super.initState();
    _cargarTodo();
  }

  @override
  void dispose() {
    for (final subscription in _syncSubscriptions) {
      subscription.cancel();
    }
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _cargarTodo() async {
    _logDart('MainScreen._cargarTodo started');
    final prefs = await SharedPreferences.getInstance();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    _logDart('MainScreen._cargarTodo uid=${uid ?? "null"}');
    if (uid != null) _cloudSync = UvidaCloudSync(uid);
    final legacyOwner = prefs.getString('_uvida_legacy_owner_uid');
    final canUseLegacy = uid == null || legacyOwner == null || legacyOwner == uid;
    if (uid != null && legacyOwner == null) {
      await prefs.setString('_uvida_legacy_owner_uid', uid);
    }

    String? readStored(String key) {
      if (uid != null) {
        final scoped = prefs.getString(_dataKey(uid, key));
        if (scoped != null) return scoped;
      }
      return canUseLegacy ? prefs.getString(key) : null;
    }

    List<T> decodeList<T>(String key, T Function(Map<String, dynamic>) decode) {
      final raw = readStored(key);
      if (raw == null || raw.isEmpty) return <T>[];
      dynamic decoded;
      try {
        decoded = jsonDecode(raw);
      } catch (error) {
        debugPrint('No se pudieron leer datos locales de $key: $error');
        return <T>[];
      }
      if (decoded is! List) return <T>[];
      final records = <T>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          records.add(decode(Map<String, dynamic>.from(item)));
        } catch (error) {
          debugPrint('Se omitió un registro local inválido de $key: $error');
        }
      }
      return records;
    }
    final loadedGlicemias = decodeList('uvida_glicemias', Glicemia.fromJson);
    final loadedPresiones = decodeList('uvida_presiones', Presion.fromJson);
    final loadedMedicamentos = decodeList('uvida_medicamentos', Medicamento.fromJson);
    final loadedMovimientos = decodeList('uvida_movimientos', Movimiento.fromJson);
    final loadedCompras = decodeList('uvida_compras', Compra.fromJson);
    final loadedCitas = decodeList('uvida_citas', Cita.fromJson);
    _assignLegacyIds('glicemias', loadedGlicemias);
    _assignLegacyIds('presiones', loadedPresiones);
    _assignLegacyIds('medicamentos', loadedMedicamentos);
    _assignLegacyIds('movimientos', loadedMovimientos);
    _assignLegacyIds('compras', loadedCompras);
    _assignLegacyIds('citas', loadedCitas);

    var loadedInsulina = <bool>[false, false, false, false, false];
    final rawInsulina = readStored('uvida_insulina');
    _hasStoredInsulina = rawInsulina != null;
    if (rawInsulina != null && rawInsulina.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawInsulina) as List;
        if (decoded.length == 5) loadedInsulina = decoded.map((value) => value == true).toList();
      } catch (error) {
        debugPrint('No se pudieron leer marcas locales de insulina: $error');
      }
    }

    if (!mounted) return;
    setState(() {
      glicemias..clear()..addAll(loadedGlicemias);
      presiones..clear()..addAll(loadedPresiones);
      medicamentos..clear()..addAll(loadedMedicamentos);
      movimientos..clear()..addAll(loadedMovimientos);
      compras..clear()..addAll(loadedCompras);
      citas..clear()..addAll(loadedCitas);
      insulinaHoy = loadedInsulina;
    });
    await _guardarTodo();
    _logDart('MainScreen._cargarTodo local data saved');
    unawaited(_syncMedicationReminders());
    unawaited(_syncAppointmentReminders());

    if (uid == null) return;

    var installationId = prefs.getString('_uvida_installation_id');
    if (installationId == null || installationId.isEmpty) {
      installationId = _newRecordId();
      await prefs.setString('_uvida_installation_id', installationId);
    }
    _installationId = installationId;
    _logDart('MainScreen._cargarTodo installationId=$_installationId');
    try { _logDart('MainScreen._cargarTodo ensureLegacyMigration start'); await _ensureLegacyMigration(); _logDart('MainScreen._cargarTodo ensureLegacyMigration done'); } catch (error, st) { _logDart('No se pudo completar la migración local a Firestore', error, st); }

    try {
      _logDart('MainScreen._cargarTodo subscribing records');
      _escucharRegistros('glicemias', Glicemia.fromJson, glicemias);
      _escucharRegistros('presiones', Presion.fromJson, presiones);
      _escucharRegistros('medicamentos', Medicamento.fromJson, medicamentos);
      _escucharRegistros('movimientos', Movimiento.fromJson, movimientos);
      _escucharRegistros('compras', Compra.fromJson, compras);
      _escucharRegistros('citas', Cita.fromJson, citas);
      _escucharInsulina();
      _logDart('MainScreen._cargarTodo subscriptions set');
    } catch (error, st) {
      _logDart('No se pudieron activar listeners de Firestore', error, st);
    }
  }

  Future<void> _guardarTodo() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    String key(String legacyKey) => uid == null ? legacyKey : _dataKey(uid, legacyKey);
    await prefs.setString(key('uvida_glicemias'), jsonEncode(glicemias.map((record) => record.toJson()).toList()));
    await prefs.setString(key('uvida_presiones'), jsonEncode(presiones.map((record) => record.toJson()).toList()));
    await prefs.setString(key('uvida_medicamentos'), jsonEncode(medicamentos.map((record) => record.toJson()).toList()));
    await prefs.setString(key('uvida_movimientos'), jsonEncode(movimientos.map((record) => record.toJson()).toList()));
    await prefs.setString(key('uvida_compras'), jsonEncode(compras.map((record) => record.toJson()).toList()));
    await prefs.setString(key('uvida_citas'), jsonEncode(citas.map((record) => record.toJson()).toList()));
    await prefs.setString(key('uvida_insulina'), jsonEncode(insulinaHoy));
  }

  void _cambiar(void Function() cambio) {
    setState(cambio);
    unawaited(_guardarTodo());
  }

  void _guardarRegistro(String collection, _UvidaRecord record) {
    final sync = _cloudSync;
    if (sync == null) return;
    unawaited(sync.saveRecord(collection, record.id, record.toJson()).catchError((Object error) {
      debugPrint('No se pudo guardar $collection en Firestore: $error');
    }));
  }

  void _agregarRegistro<T extends _UvidaRecord>(String collection, List<T> target, T record, {bool primero = false}) {
    if (record.id.isEmpty) record.id = _newRecordId();
    _cambiar(() { primero ? target.insert(0, record) : target.add(record); });
    _guardarRegistro(collection, record);
  }

  void _editarRegistro<T extends _UvidaRecord>(String collection, List<T> target, int index, T record) {
    if (index < 0 || index >= target.length) return;
    record.id = target[index].id;
    _cambiar(() => target[index] = record);
    _guardarRegistro(collection, record);
  }

  void _eliminarRegistro<T extends _UvidaRecord>(String collection, List<T> target, int index) {
    if (index < 0 || index >= target.length) return;
    final id = target[index].id;
    _cambiar(() => target.removeAt(index));
    final sync = _cloudSync;
    if (sync != null) unawaited(sync.deleteRecord(collection, id).catchError((Object error) {
      debugPrint('No se pudo eliminar $collection en Firestore: $error');
    }));
  }

  void _escucharRegistros<T extends _UvidaRecord>(String collection, T Function(Map<String, dynamic>) decode, List<T> target) {
    final sync = _cloudSync;
    if (sync == null) return;
    final subscription = sync.watchRecords(collection).listen((snapshot) async {
      if (!mounted) return;
      var keepLocalRecords = snapshot.metadata.isFromCache;
      if (!snapshot.metadata.isFromCache && !_migrationCompleted) {
        try {
          keepLocalRecords = await _ensureLegacyMigration();
        } catch (error) {
          keepLocalRecords = true;
          debugPrint('Se reintentará la migración de $collection al recuperar conexión: $error');
        }
      }
      final documents = snapshot.docs.toList();
      DateTime timestamp(Map<String, dynamic> data) {
        final value = data['updatedAt'];
        return value is Timestamp ? value.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
      }
      documents.sort((a, b) => timestamp(b.data()).compareTo(timestamp(a.data())));
      final records = documents.map((document) {
        final data = document.data();
        data['id'] = document.id;
        return decode(data);
      }).toList();
      if (keepLocalRecords) {
        final ids = records.map((record) => record.id).toSet();
        for (final local in target) {
          if (ids.add(local.id)) records.add(local);
        }
      }
      if (!mounted) return;
      setState(() { target..clear()..addAll(records); });
      await _guardarTodo();
      if (collection == 'medicamentos') {
        unawaited(_syncMedicationReminders());
      }
      if (collection == 'citas') {
        unawaited(_syncAppointmentReminders());
      }
    }, onError: (Object error) {
      debugPrint('Error sincronizando $collection: $error');
    });
    _syncSubscriptions.add(subscription);
  }

  void _escucharInsulina() {
    final sync = _cloudSync;
    if (sync == null) return;
    final subscription = sync.watchRecords('insulina').listen((snapshot) async {
      if (!mounted) return;
      if (!snapshot.metadata.isFromCache && !_migrationCompleted) {
        try { await _ensureLegacyMigration(); } catch (error) { debugPrint('Se reintentará la migración de insulina al recuperar conexión: $error'); }
      }
      final matching = snapshot.docs.where((document) => document.id == 'hoy');
      if (matching.isEmpty) return;
      final raw = matching.first.data()['marcas'];
      if (raw is! List || raw.length != 5) return;
      final remote = raw.map((value) => value == true).toList();
      _hasStoredInsulina = true;
      setState(() => insulinaHoy = remote);
      await _guardarTodo();
    }, onError: (Object error) {
      debugPrint('Error sincronizando insulina: $error');
    });
    _syncSubscriptions.add(subscription);
  }
  void _guardarInsulina() {
    final sync = _cloudSync;
    if (sync == null) return;
    unawaited(sync.saveRecord('insulina', 'hoy', {'marcas': List<bool>.from(insulinaHoy)}).catchError((Object error) {
      debugPrint('No se pudo guardar insulina en Firestore: $error');
    }));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(nombre: widget.nombre, emergencia: widget.emergencia, correo: widget.correo, onCambiarCorreo: widget.onCambiarCorreo, fotoPath: widget.fotoPath, onEditarNombre: widget.onEditarNombre, onCambiarFoto: widget.onCambiarFoto, insulinaHoy: insulinaHoy, onToggleInsulina: (i) { _cambiar(() => insulinaHoy[i] = !insulinaHoy[i]); _guardarInsulina(); }, glicemias: glicemias, saldo: saldo, onGoSalud: () => _irA(1), onGoMedicamentos: () => _irA(2), onGoDinero: () => _irA(3), onGoCompras: () => _irA(4), onGoCitas: () => _irA(5), scrollController: _scroll),
      SaludPage(glicemias: glicemias, presiones: presiones, onAddGlicemia: (record) => _agregarRegistro('glicemias', glicemias, record, primero: true), onAddPresion: (record) => _agregarRegistro('presiones', presiones, record, primero: true), onDeleteGlicemia: (i) => _eliminarRegistro('glicemias', glicemias, i), onDeletePresion: (i) => _eliminarRegistro('presiones', presiones, i), onEditGlicemia: (i, record) => _editarRegistro('glicemias', glicemias, i, record), onEditPresion: (i, record) => _editarRegistro('presiones', presiones, i, record)),
      MedicamentosPage(medicamentos: medicamentos, onAdd: (record) => _agregarRegistro('medicamentos', medicamentos, record), onToggle: (i) { if (i >= 0 && i < medicamentos.length) { _cambiar(() => medicamentos[i].tomado = !medicamentos[i].tomado); _guardarRegistro('medicamentos', medicamentos[i]); } }, onDelete: (i) => _eliminarRegistro('medicamentos', medicamentos, i), onEdit: (i, record) => _editarRegistro('medicamentos', medicamentos, i, record)),
      DineroPage(movimientos: movimientos, saldo: saldo, onAdd: (record) => _agregarRegistro('movimientos', movimientos, record, primero: true), onDelete: (i) => _eliminarRegistro('movimientos', movimientos, i), onEdit: (i, record) => _editarRegistro('movimientos', movimientos, i, record)),
      ComprasPage(compras: compras, onAdd: (record) => _agregarRegistro('compras', compras, record), onToggle: (i) { if (i >= 0 && i < compras.length) { final c = compras[i]; final now = DateTime.now().toIso8601String(); final updated = Compra(id: c.id, nombre: c.nombre, codigo: c.codigo, comprado: !c.comprado, cantidad: c.cantidad, unidad: c.unidad, precio: c.precio, categoria: c.categoria, nota: c.nota, fechaCreacion: c.fechaCreacion, compradoEn: !c.comprado ? now : c.compradoEn); _editarRegistro('compras', compras, i, updated); } }, onDelete: (i) => _eliminarRegistro('compras', compras, i), onEdit: (i, record) => _editarRegistro('compras', compras, i, record)),
      CitasPage(citas: citas, onAdd: (record) => _agregarRegistro('citas', citas, record), onDelete: (i) => _eliminarRegistro('citas', citas, i), onEdit: (i, record) => _editarRegistro('citas', citas, i, record)),
      PerfilPage(nombre: widget.nombre, emergencia: widget.emergencia, correo: widget.correo, onCambiarCorreo: widget.onCambiarCorreo, fotoPath: widget.fotoPath, onEditarNombre: widget.onEditarNombre, onCambiarEmergencia: widget.onCambiarEmergencia, onCambiarFoto: widget.onCambiarFoto),
    ];
    final width = MediaQuery.of(context).size.width;
    final compact = width < 430;
    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        indicatorColor: uvidaGreen.withOpacity(0.15),
        labelBehavior: compact ? NavigationDestinationLabelBehavior.onlyShowSelected : NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: 'Salud'),
          NavigationDestination(icon: Icon(Icons.medication_outlined), selectedIcon: Icon(Icons.medication), label: 'Medicina'),
          NavigationDestination(icon: Icon(Icons.attach_money), selectedIcon: Icon(Icons.attach_money), label: 'Dinero'),
          NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: 'Compras'),
          NavigationDestination(icon: Icon(Icons.calendar_today_outlined), selectedIcon: Icon(Icons.calendar_today), label: 'Citas'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
// ================= INICIO =================
class HomePage extends StatelessWidget {
  final String nombre;
  final String emergencia;
  final String correo;
  final String? fotoPath;
  final VoidCallback onEditarNombre;
  final VoidCallback onCambiarFoto;
  final VoidCallback onCambiarCorreo;
  final List<bool> insulinaHoy;
  final Function(int) onToggleInsulina;
  final List<Glicemia> glicemias;
  final double saldo;
  final VoidCallback onGoSalud;
  final VoidCallback onGoMedicamentos;
  final VoidCallback onGoDinero;
  final VoidCallback onGoCompras;
  final VoidCallback onGoCitas;
  final ScrollController scrollController;
  const HomePage({
    super.key,
    required this.nombre,
    required this.emergencia,
    required this.correo,
    required this.fotoPath,
    required this.onEditarNombre,
    required this.onCambiarFoto,
    required this.onCambiarCorreo,
    required this.insulinaHoy,
    required this.onToggleInsulina,
    required this.glicemias,
    required this.saldo,
    required this.onGoSalud,
    required this.onGoMedicamentos,
    required this.onGoDinero,
    required this.onGoCompras,
    required this.onGoCitas,
    required this.scrollController,
  });

  static const List<String> _horasInsulina = [
    '7:00 AM - Transparente',
    '7:00 AM - Lechosa',
    '1:00 PM - Transparente',
    '7:00 PM - Transparente',
    '7:00 PM - Lechosa',
  ];

  void _abrirControlInsulina(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setModal) {
          final puestas = insulinaHoy.where((e) => e).length;
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewPadding.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(4)))),
                const SizedBox(height: 14),
                Row(children: [
                  const Expanded(child: Text('Control de insulina', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                  Text('$puestas/5', style: const TextStyle(fontWeight: FontWeight.bold, color: uvidaBlue)),
                ]),
                const SizedBox(height: 4),
                const Text('Marca manualmente cada dosis cuando la apliques.', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _horasInsulina.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final marcada = insulinaHoy[i];
                      return Material(
                        color: marcada ? uvidaGreen.withOpacity(0.10) : Theme.of(ctx).cardColor,
                        borderRadius: BorderRadius.circular(14),
                        child: CheckboxListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          title: Text(_horasInsulina[i], style: const TextStyle(fontWeight: FontWeight.w500)),
                          subtitle: Text(marcada ? 'Registrada' : 'Pendiente'),
                          value: marcada,
                          activeColor: uvidaGreen,
                          onChanged: (_) {
                            onToggleInsulina(i);
                            setModal(() {});
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: FilledButton.styleFrom(backgroundColor: uvidaGreen, foregroundColor: Colors.white),
                    child: const Text('Listo'),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _avatar() {
    if (fotoPath != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Image.file(File(fotoPath!), width: 52, height: 52, fit: BoxFit.cover),
      );
    }
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(color: temaUvida(temaUvidaNotifier.value).cardColor, borderRadius: BorderRadius.circular(26)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Image.asset('assets/logo.png', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.favorite, color: uvidaGreen)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final puestas = insulinaHoy.where((e) => e).length;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final width = MediaQuery.of(context).size.width;
    final maxContentWidth = width >= 1200 ? 1100.0 : (width >= 700 ? 900.0 : 700.0);
    final horizontal = width < 400 ? 14.0 : 20.0;

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: onEditarNombre,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(horizontal, MediaQuery.of(context).padding.top + 16, horizontal, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [uvidaGreen, uvidaBlue], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  _avatar(),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('UVIDA', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                      Text('Unidad de Vida y Salud', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ]),
                  ),
                  IconButton(onPressed: onEditarNombre, icon: const Icon(Icons.edit, color: Colors.white), tooltip: 'Editar nombre'),
                ]),
                const SizedBox(height: 20),
                Text('Hola, $nombre', style: TextStyle(color: Colors.white, fontSize: width < 400 ? 24 : 30, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Toca aquí para editar tu nombre', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: LayoutBuilder(builder: (context, c) {
                      final compact = c.maxWidth < 420;
                      final saldoWidget = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('₡${saldo.toStringAsFixed(0)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        const Text('Saldo actual', style: TextStyle(color: Colors.grey)),
                      ]);
                      final btn = FilledButton(
                        onPressed: onGoDinero,
                        style: FilledButton.styleFrom(backgroundColor: uvidaGreen, foregroundColor: Colors.white),
                        child: const Text('Ver Dinero'),
                      );
                      if (compact) {
                        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [saldoWidget, const SizedBox(height: 12), SizedBox(width: double.infinity, child: btn)]);
                      }
                      return Row(children: [Expanded(child: saldoWidget), btn]);
                    }),
                  ),
                ),
                const SizedBox(height: 12),
                _MenuCard(
                  icon: Icons.bloodtype,
                  color: Colors.blue,
                  titulo: 'Control de insulina',
                  subtitulo: '$puestas de 5 dosis registradas\nToca para consultar y registrar tus dosis',
                  onTap: () => _abrirControlInsulina(context),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: Colors.blue.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                    child: Text('$puestas/5', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                  ),
                ),
                _MenuCard(icon: Icons.medication, color: Colors.green, titulo: 'Medicamentos', subtitulo: 'Toca para abrir', onTap: onGoMedicamentos),
                _MenuCard(icon: Icons.favorite, color: Colors.red, titulo: 'Mi Salud', subtitulo: glicemias.isEmpty ? 'Glicemia y presión - Toca para agregar' : 'Glicemia: ${glicemias.first.valor} mg/dL • Toca para ver más', onTap: onGoSalud),
                _MenuCard(icon: Icons.attach_money, color: Colors.green, titulo: 'Dinero', subtitulo: 'Toca para abrir', onTap: onGoDinero),
                _MenuCard(icon: Icons.shopping_cart, color: Colors.orange, titulo: 'Compras', subtitulo: 'Toca para abrir', onTap: onGoCompras),
                _MenuCard(icon: Icons.calendar_today, color: Colors.purple, titulo: 'Citas', subtitulo: 'Toca para abrir', onTap: onGoCitas),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(isDark ? 0.16 : 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.withOpacity(0.25)),
                  ),
                  child: Column(children: [
                    const Text('¿Emergencia?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.red)),
                    const SizedBox(height: 4),
                    Text('Llamar a Emergencias $emergencia', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.75)), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => launchUrl(Uri.parse('tel:$emergencia')),
                        icon: const Icon(Icons.emergency),
                        label: Text('LLAMAR $emergencia'),
                        style: FilledButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, minimumSize: const Size(0, 48)),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ],
    );

    return Scrollbar(
      controller: scrollController,
      child: SingleChildScrollView(
        controller: scrollController,
        child: content,
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;
  final Widget? trailing;
  const _MenuCard({required this.icon, required this.color, required this.titulo, required this.subtitulo, required this.onTap, this.trailing});
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            CircleAvatar(backgroundColor: color.withOpacity(0.15), child: Icon(icon, color: color)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 2),
              Text(subtitulo, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.72))),
            ])),
            const SizedBox(width: 8),
            trailing ?? const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ]),
        ),
      ),
    );
  }
}

// ================= SALUD =================
class SaludPage extends StatefulWidget {
  final List<Glicemia> glicemias;
  final List<Presion> presiones;
  final Function(Glicemia) onAddGlicemia;
  final Function(Presion) onAddPresion;
  final Function(int) onDeleteGlicemia;
  final Function(int) onDeletePresion;
  final Function(int, Glicemia) onEditGlicemia;
  final Function(int, Presion) onEditPresion;
  const SaludPage({super.key, required this.glicemias, required this.presiones, required this.onAddGlicemia, required this.onAddPresion, required this.onDeleteGlicemia, required this.onDeletePresion, required this.onEditGlicemia, required this.onEditPresion});
  @override
  State<SaludPage> createState() => _SaludPageState();
}

class _SaludPageState extends State<SaludPage> with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); }
  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  String estadoGlicemia(int v) { if (v < 70) return 'BAJA'; if (v <= 140) return 'NORMAL'; if (v <= 180) return 'ALTA'; return 'MUY ALTA'; }
  Color colorGlicemia(int v) { if (v < 70) return Colors.blue; if (v <= 140) return Colors.green; if (v <= 180) return Colors.orange; return Colors.red; }
  String estadoPresion(int a, int b) { if (a < 120 && b < 80) return 'NORMAL'; if (a < 130 && b < 85) return 'NORMAL ALTA'; if (a < 140 && b < 90) return 'ALTA'; return 'MUY ALTA'; }
  Color colorPresion(int a, int b) { if (a < 120 && b < 80) return Colors.green; if (a < 130 && b < 85) return Colors.teal; if (a < 140 && b < 90) return Colors.orange; return Colors.red; }

  void _addGlicemia() {
    final valorC = TextEditingController();
    String momento = 'Antes de comer';
    showDialog(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
      title: const Text('Nueva Glicemia'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: valorC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Valor mg/dL Ej: 110')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: momento, items: const [
          DropdownMenuItem(value: 'Antes de comer', child: Text('Antes de comer')),
          DropdownMenuItem(value: 'Después de comer', child: Text('Después de comer')),
          DropdownMenuItem(value: 'En ayunas', child: Text('En ayunas')),
          DropdownMenuItem(value: 'Antes de dormir', child: Text('Antes de dormir')),
        ], onChanged: (v) => setS(() => momento = v ?? momento), decoration: const InputDecoration(labelText: 'Momento')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: () {
          if (valorC.text.isNotEmpty) {
            widget.onAddGlicemia(Glicemia(fecha: '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', hora: TimeOfDay.now().format(context), valor: int.tryParse(valorC.text) ?? 0, momento: momento));
            Navigator.pop(context);
          }
        }, child: const Text('Guardar')),
      ],
    )));
  }

  void _editGlicemia(int i) {
    final g = widget.glicemias[i];
    final valorC = TextEditingController(text: '${g.valor}');
    String momento = g.momento;
    showDialog(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
      title: const Text('Editar Glicemia'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: valorC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Valor mg/dL')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: momento, items: const [
          DropdownMenuItem(value: 'Antes de comer', child: Text('Antes de comer')),
          DropdownMenuItem(value: 'Después de comer', child: Text('Después de comer')),
          DropdownMenuItem(value: 'En ayunas', child: Text('En ayunas')),
          DropdownMenuItem(value: 'Antes de dormir', child: Text('Antes de dormir')),
        ], onChanged: (v) => setS(() => momento = v ?? momento), decoration: const InputDecoration(labelText: 'Momento')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: () {
          if (valorC.text.isNotEmpty) {
            widget.onEditGlicemia(i, Glicemia(fecha: g.fecha, hora: g.hora, valor: int.tryParse(valorC.text) ?? g.valor, momento: momento));
            Navigator.pop(context);
          }
        }, child: const Text('Guardar cambios')),
      ],
    )));
  }

  void _addPresion() {
    final altaC = TextEditingController();
    final bajaC = TextEditingController();
    final pulsoC = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Nueva Presión Arterial'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: altaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Alta (Ej: 120)')),
        const SizedBox(height: 10),
        TextField(controller: bajaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Baja (Ej: 80)')),
        const SizedBox(height: 10),
        TextField(controller: pulsoC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pulso (Ej: 72)')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: () {
          if (altaC.text.isNotEmpty && bajaC.text.isNotEmpty) {
            widget.onAddPresion(Presion(fecha: '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', hora: TimeOfDay.now().format(context), alta: int.tryParse(altaC.text) ?? 0, baja: int.tryParse(bajaC.text) ?? 0, pulso: int.tryParse(pulsoC.text) ?? 0));
            Navigator.pop(context);
          }
        }, child: const Text('Guardar')),
      ],
    ));
  }

  void _editPresion(int i) {
    final p = widget.presiones[i];
    final altaC = TextEditingController(text: '${p.alta}');
    final bajaC = TextEditingController(text: '${p.baja}');
    final pulsoC = TextEditingController(text: '${p.pulso}');
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Editar Presión'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: altaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Alta')),
        const SizedBox(height: 10),
        TextField(controller: bajaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Baja')),
        const SizedBox(height: 10),
        TextField(controller: pulsoC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pulso')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: () {
          widget.onEditPresion(i, Presion(fecha: p.fecha, hora: p.hora, alta: int.tryParse(altaC.text) ?? p.alta, baja: int.tryParse(bajaC.text) ?? p.baja, pulso: int.tryParse(pulsoC.text) ?? p.pulso));
          Navigator.pop(context);
        }, child: const Text('Guardar cambios')),
      ],
    ));
  }

  Widget _headerCard({required IconData icon, required Color color, required String title, required String value, required String buttonLabel, required VoidCallback onAdd}) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(builder: (context, c) {
          final compact = c.maxWidth < 430;
          final info = Row(children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            ])),
          ]);
          final btn = FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: Text(buttonLabel), style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white));
          if (compact) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [info, const SizedBox(height: 12), SizedBox(width: double.infinity, child: btn)]);
          }
          return Row(children: [Expanded(child: info), const SizedBox(width: 12), btn]);
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi Salud'), bottom: TabBar(controller: _tab, labelColor: uvidaGreen, tabs: const [Tab(icon: Icon(Icons.bloodtype), text: 'Glicemia'), Tab(icon: Icon(Icons.monitor_heart), text: 'Presión')])),
      body: TabBarView(controller: _tab, children: [
        Column(children: [
          _headerCard(icon: Icons.bloodtype, color: Colors.orange, title: 'Última Glicemia', value: widget.glicemias.isEmpty ? '--' : '${widget.glicemias.first.valor} mg/dL', buttonLabel: 'Agregar', onAdd: _addGlicemia),
          Expanded(child: widget.glicemias.isEmpty ? const Center(child: Text('No hay registros todavía.')) : ListView.builder(itemCount: widget.glicemias.length, itemBuilder: (c, i) {
            final g = widget.glicemias[i];
            final col = colorGlicemia(g.valor);
            return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: ListTile(
              leading: CircleAvatar(backgroundColor: col.withOpacity(0.15), child: Icon(Icons.bloodtype, color: col)),
              title: Text('${g.valor} mg/dL - ${estadoGlicemia(g.valor)}', style: TextStyle(fontWeight: FontWeight.bold, color: col)),
              subtitle: Text('${g.fecha}  ${g.hora}  •  ${g.momento}'),
              trailing: Wrap(spacing: 0, children: [
                IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editGlicemia(i)),
                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.grey), onPressed: () => widget.onDeleteGlicemia(i)),
              ]),
            ));
          })),
        ]),
        Column(children: [
          _headerCard(icon: Icons.monitor_heart, color: Colors.red, title: 'Última Presión', value: widget.presiones.isEmpty ? '--' : '${widget.presiones.first.alta}/${widget.presiones.first.baja}', buttonLabel: 'Agregar', onAdd: _addPresion),
          Expanded(child: widget.presiones.isEmpty ? const Center(child: Text('No hay registros todavía.')) : ListView.builder(itemCount: widget.presiones.length, itemBuilder: (c, i) {
            final p = widget.presiones[i];
            final col = colorPresion(p.alta, p.baja);
            return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: ListTile(
              leading: CircleAvatar(backgroundColor: col.withOpacity(0.15), child: Icon(Icons.monitor_heart, color: col)),
              title: Text('${p.alta}/${p.baja}  •  Pulso ${p.pulso}  - ${estadoPresion(p.alta, p.baja)}', style: TextStyle(fontWeight: FontWeight.bold, color: col)),
              subtitle: Text('${p.fecha}  ${p.hora}'),
              trailing: Wrap(spacing: 0, children: [
                IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editPresion(i)),
                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.grey), onPressed: () => widget.onDeletePresion(i)),
              ]),
            ));
          })),
        ]),
      ]),
    );
  }
}

// ================= MEDICAMENTOS =================
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.06), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Flexible(child: Text(label, style: const TextStyle(fontSize: 12))),
      ]),
    );
  }
}

class MedicamentosPage extends StatelessWidget {
  final List<Medicamento> medicamentos;
  final Function(Medicamento) onAdd;
  final Function(int) onToggle;
  final Function(int) onDelete;
  final Function(int, Medicamento) onEdit;
  const MedicamentosPage({super.key, required this.medicamentos, required this.onAdd, required this.onToggle, required this.onDelete, required this.onEdit});

  static const List<String> _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  Future<void> _mostrarFormulario(BuildContext context, {Medicamento? existente, String codigoInicial = ''}) async {
    final n = TextEditingController(text: existente?.nombre ?? (codigoInicial.isNotEmpty ? 'Medicamento $codigoInicial' : ''));
    final d = TextEditingController(text: existente?.dosis ?? '');
    final h = TextEditingController(text: existente?.hora ?? '');
    bool recordatorioActivo = existente?.recordatorioActivo ?? false;
    String horaRecordatorio = existente?.horaRecordatorio ?? '';
    List<int> diasSemana = List<int>.from(existente?.diasSemana ?? <int>[1, 2, 3, 4, 5, 6, 7]);
    TimeOfDay? horaSel;
    final parsed = MedicationNotificationService.parseHora(horaRecordatorio.isNotEmpty ? horaRecordatorio : h.text);
    if (parsed != null) {
      final hs = TimeOfDay(hour: parsed.$1, minute: parsed.$2);
      horaSel = hs;
      horaRecordatorio = MedicationNotificationService.formatHora(hs.hour, hs.minute);
      if (h.text.trim().isEmpty) h.text = _formatoHoraAmPm(hs);
    }

    final resultado = await showDialog<Medicamento>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) {
          String textoHora() {
            final hs = horaSel;
            if (hs == null) return 'Elegir hora del recordatorio';
            return 'Hora: ${_formatoHoraAmPm(hs)} (24h ${MedicationNotificationService.formatHora(hs.hour, hs.minute)})';
          }

          return AlertDialog(
            title: Text(existente == null ? (codigoInicial.isNotEmpty ? 'Medicamento Escaneado' : 'Nuevo Medicamento') : 'Editar Medicamento'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (codigoInicial.isNotEmpty) Text('Código: $codigoInicial', style: const TextStyle(fontWeight: FontWeight.bold)),
                if (codigoInicial.isNotEmpty) const SizedBox(height: 12),
                TextField(controller: n, decoration: const InputDecoration(labelText: 'Nombre del medicamento', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: d, decoration: const InputDecoration(labelText: 'Dosis Ej: 500mg', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: h, decoration: const InputDecoration(labelText: 'Hora (texto) Ej: 7:00 AM', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Activar recordatorio'),
                  subtitle: Text(MedicationNotificationService.instance.supportsReminders
                      ? 'Notificación local en este dispositivo'
                      : 'No disponible en esta plataforma'),
                  value: recordatorioActivo,
                  onChanged: (v) => setS(() => recordatorioActivo = v),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.access_time),
                  title: Text(textoHora()),
                  subtitle: horaSel == null
                      ? const Text('Seleccione AM o PM antes de guardar')
                      : Text('Vista previa: ${_formatoHoraAmPm(horaSel!)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: ctx,
                      initialTime: horaSel ?? const TimeOfDay(hour: 7, minute: 0),
                      builder: (context, child) => MediaQuery(
                        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setS(() {
                        horaSel = picked;
                        horaRecordatorio = MedicationNotificationService.formatHora(picked.hour, picked.minute);
                        h.text = _formatoHoraAmPm(picked); // muestra AM/PM claramente
                      });
                    }
                  },
                ),
                const Align(alignment: Alignment.centerLeft, child: Text('Días de repetición', style: TextStyle(fontWeight: FontWeight.bold))),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  children: List.generate(7, (i) {
                    final day = i + 1;
                    final selected = diasSemana.contains(day);
                    return FilterChip(
                      label: Text(_dias[i]),
                      selected: selected,
                      onSelected: (v) => setS(() {
                        if (v) {
                          if (!diasSemana.contains(day)) diasSemana.add(day);
                        } else {
                          diasSemana.remove(day);
                        }
                        diasSemana.sort();
                      }),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Los recordatorios se programan localmente en este dispositivo (Android/iOS). La sincronización de datos no crea notificaciones duplicadas.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () {
                  if (n.text.trim().isEmpty) return;
                  if (recordatorioActivo && horaSel == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Elija la hora del recordatorio o desactive el recordatorio.')));
                    return;
                  }
                  final hs = horaSel;
                  final med = Medicamento(
                    id: existente?.id,
                    nombre: n.text.trim(),
                    dosis: d.text.trim(),
                    hora: h.text.trim(),
                    codigo: existente?.codigo ?? codigoInicial,
                    tomado: existente?.tomado ?? false,
                    recordatorioActivo: recordatorioActivo && hs != null,
                    horaRecordatorio: hs == null ? '' : MedicationNotificationService.formatHora(hs.hour, hs.minute),
                    diasSemana: diasSemana.isEmpty ? <int>[1, 2, 3, 4, 5, 6, 7] : List<int>.from(diasSemana),
                  );
                  Navigator.pop(ctx, med);
                },
                child: Text(existente == null ? 'Guardar' : 'Guardar cambios'),
              ),
            ],
          );
        },
      ),
    );

    if (resultado == null) return;
    MedicationNotificationResult? notifResult;
    if (existente == null) {
      onAdd(resultado);
      notifResult = await MedicationNotificationService.instance.syncMedication(
        id: resultado.id, nombre: resultado.nombre, dosis: resultado.dosis, hora: resultado.hora,
        horaRecordatorio: resultado.horaRecordatorio, recordatorioActivo: resultado.recordatorioActivo, diasSemana: resultado.diasSemana,
      );
    } else {
      final idx = medicamentos.indexWhere((m) => m.id == existente.id);
      if (idx >= 0) {
        onEdit(idx, resultado);
        notifResult = await MedicationNotificationService.instance.syncMedication(
          id: resultado.id, nombre: resultado.nombre, dosis: resultado.dosis, hora: resultado.hora,
          horaRecordatorio: resultado.horaRecordatorio, recordatorioActivo: resultado.recordatorioActivo, diasSemana: resultado.diasSemana,
        );
      }
    }
    if (notifResult != null && context.mounted) {
      final ok = notifResult.ok;
      final msg = notifResult.message;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? msg : 'Recordatorio no confirmado: $msg')));
    }
  }

  Future<void> _escanear(BuildContext context) async {
    final codigo = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScanPage(titulo: 'Escanear Medicamento')));
    if (codigo == null || codigo.isEmpty) return;
    if (!context.mounted) return;
    await _mostrarFormulario(context, codigoInicial: codigo);
  }

  Future<void> _agregarManual(BuildContext context) async {
    await _mostrarFormulario(context);
  }

  Future<void> _editar(BuildContext context, int i) async {
    await _mostrarFormulario(context, existente: medicamentos[i]);
  }

  Future<void> _eliminar(BuildContext context, int i) async {
    final med = medicamentos[i];
    await MedicationNotificationService.instance.cancelMedicationReminders(med.id);
    onDelete(i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Medicamentos'), actions: [
        IconButton(icon: const Icon(Icons.qr_code_scanner), tooltip: 'Escanear medicamento', onPressed: () => _escanear(context)),
      ]),
      floatingActionButton: Column(mainAxisSize: MainAxisSize.min, children: [
        FloatingActionButton(heroTag: 'scan_med', onPressed: () => _escanear(context), backgroundColor: Colors.blue, foregroundColor: Colors.white, tooltip: 'Escanear producto', child: const Icon(Icons.qr_code_scanner)),
        const SizedBox(height: 10),
        FloatingActionButton(heroTag: 'add_med', onPressed: () => _agregarManual(context), backgroundColor: uvidaGreen, foregroundColor: Colors.white, child: const Icon(Icons.add)),
      ]),
      body: medicamentos.isEmpty
          ? const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Sin medicamentos.\nToque + para agregar o el botón azul para ESCANEAR.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16))))
          : ListView.builder(
              itemCount: medicamentos.length,
              itemBuilder: (c, i) {
                final m = medicamentos[i];
                final dias = (m.diasSemana.length == 7) ? 'Todos los días' : m.diasSemana.map((d) => _dias[d - 1]).join(', ');
                final horaMostrar = m.horaRecordatorio.isNotEmpty ? _horaAmPmDesde24(m.horaRecordatorio) : m.hora;
                final recordatorio = m.recordatorioActivo && horaMostrar.isNotEmpty ? '🔔 $horaMostrar ($dias)' : 'Sin recordatorio';
                final estado = m.tomado ? 'Tomado ✓' : 'Pendiente';
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Checkbox(value: m.tomado, onChanged: (_) => onToggle(i)),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(m.nombre, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, decoration: m.tomado ? TextDecoration.lineThrough : null)),
                          const SizedBox(height: 4),
                          Wrap(spacing: 8, runSpacing: 4, children: [
                            _InfoChip(icon: Icons.medication_outlined, label: m.dosis.isNotEmpty ? m.dosis : 'Sin dosis'),
                            _InfoChip(icon: Icons.schedule, label: m.hora.isNotEmpty ? m.hora : 'Sin hora'),
                            _InfoChip(icon: m.tomado ? Icons.check_circle_outline : Icons.radio_button_unchecked, label: estado),
                          ]),
                          const SizedBox(height: 8),
                          Text(recordatorio, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.78))),
                          if (m.codigo.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Código: ${m.codigo}', style: const TextStyle(color: Colors.grey))),
                        ])),
                      ]),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TextButton.icon(onPressed: () => _editar(context, i), icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Editar')),
                        const SizedBox(width: 4),
                        TextButton.icon(onPressed: () => _eliminar(context, i), icon: const Icon(Icons.delete_outline, size: 18), label: const Text('Eliminar')),
                      ]),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}

// ================= DINERO =================

class DineroPage extends StatefulWidget {
  final List<Movimiento> movimientos;
  final double saldo;
  final Function(Movimiento) onAdd;
  final Function(int) onDelete;
  final Function(int, Movimiento) onEdit;
  const DineroPage({super.key, required this.movimientos, required this.saldo, required this.onAdd, required this.onDelete, required this.onEdit});
  @override
  State<DineroPage> createState() => _DineroPageState();
}

class _DineroPageState extends State<DineroPage> {
  static const List<String> _catsIngreso = ['Salario', 'Pensión', 'Ayuda familiar', 'Negocio', 'Ofrendas', 'Otros'];
  static const List<String> _catsGasto = ['Alimentación', 'Vivienda', 'Servicios públicos', 'Salud', 'Medicamentos', 'Transporte', 'Educación', 'Deudas', 'Compras', 'Otros'];
  static const List<String> _conceptosIngreso = ['Salario quincenal', 'Pensión', 'Ofrendas', 'Ayuda familiar', 'Ventas del negocio', 'Otros ingresos'];
  static const List<String> _conceptosGasto = ['Alimentación', 'Pago de electricidad', 'Pago de agua', 'Internet', 'Medicamentos', 'Citas médicas', 'Transporte', 'Vivienda', 'Otros gastos'];

  late int _mesSel;
  late int _anioSel;
  String _tipoFiltro = 'todos'; // todos|ingreso|gasto
  String _categoriaFiltro = 'Todas';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _mesSel = now.month;
    _anioSel = now.year;
  }

  double _parseMonto(String v) {
    var t = v.trim().replaceAll('₡', '').replaceAll(' ', '');
    if (t.isEmpty) return double.nan;
    // acepta coma o punto decimal; si hay ambos, asume el último como decimal
    final hasComma = t.contains(',');
    final hasDot = t.contains('.');
    if (hasComma && hasDot) {
      if (t.lastIndexOf(',') > t.lastIndexOf('.')) {
        t = t.replaceAll('.', '').replaceAll(',', '.');
      } else {
        t = t.replaceAll(',', '');
      }
    } else if (hasComma) {
      t = t.replaceAll(',', '.');
    }
    return double.tryParse(t) ?? double.nan;
  }

  String _fmtFechaCorta(DateTime d) => '${d.day}/${d.month}/${d.year}';
  String _fmtMes(int m, int y) {
    const meses = ['Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'];
    return '${meses[m - 1]} $y';
  }

  DateTime? _fechaDe(Movimiento mv) => mv.fechaDate;

  String _labelFecha(Movimiento mv) {
    final d = _fechaDe(mv);
    if (d != null) return _fmtFechaCorta(d);
    if (mv.fecha.isNotEmpty) return '${mv.fecha} (sin año)';
    return 'Sin fecha';
  }

  bool _enMesSeleccionado(Movimiento mv) {
    final d = _fechaDe(mv);
    if (d == null) return false; // no inventar año
    return d.month == _mesSel && d.year == _anioSel;
  }

  List<String> _categoriasPara(bool ingreso, {String? actual}) {
    final base = List<String>.from(ingreso ? _catsIngreso : _catsGasto);
    if (actual != null && actual.trim().isNotEmpty && !base.contains(actual.trim())) {
      base.insert(base.length - 1, actual.trim()); // conserva personalizada
    }
    return base;
  }

  Future<void> _mostrarForm({Movimiento? existente, int? index}) async {
    final c = TextEditingController(text: existente?.concepto ?? '');
    final m = TextEditingController(text: existente == null ? '' : (existente.monto % 1 == 0 ? existente.monto.toStringAsFixed(0) : existente.monto.toString()));
    final notaC = TextEditingController(text: existente?.nota ?? '');
    bool ingreso = existente?.esIngreso ?? true;
    DateTime? fechaSel = existente?.fechaDate ?? DateTime.now();
    // para registros antiguos dd/mm sin año, no preseleccionar fecha inventada
    if (existente != null && existente.fechaISO.isEmpty && existente.fechaDate == null) {
      fechaSel = null;
    }
    String categoriaSel = (existente?.categoria ?? '').trim();
    String conceptoSel = (existente?.concepto ?? '').trim();
    bool conceptoOtro = false;
    // determinar si el concepto existente es personalizado
    final conceptosIniciales = ingreso ? _conceptosIngreso : _conceptosGasto;
    if (conceptoSel.isNotEmpty && !conceptosIniciales.contains(conceptoSel)) {
      conceptoOtro = true;
    } else if (conceptoSel.isEmpty) {
      conceptoSel = '';
    }
    String? errorMonto;
    String? errorConcepto;

    final res = await showDialog<Movimiento>(
      context: context,
      builder: (_) => StatefulBuilder(builder: (ctx, setS) {
        final cats = _categoriasPara(ingreso, actual: categoriaSel.isNotEmpty ? categoriaSel : null);
        if (categoriaSel.isNotEmpty && !cats.contains(categoriaSel)) categoriaSel = '';
        final conceptos = ingreso ? _conceptosIngreso : _conceptosGasto;
        final conceptoDropdownValue = conceptoOtro ? '__OTRO__' : (conceptos.contains(conceptoSel) ? conceptoSel : (conceptoSel.isEmpty ? '' : '__OTRO__'));
        if (conceptoDropdownValue == '__OTRO__') conceptoOtro = true;
        return AlertDialog(
          title: Text(existente == null ? 'Nuevo movimiento' : 'Editar movimiento'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: ChoiceChip(label: const Text('Ingreso'), selected: ingreso, onSelected: (_) => setS(() {
                ingreso = true;
                if (categoriaSel.isNotEmpty && !_categoriasPara(true, actual: categoriaSel).contains(categoriaSel)) categoriaSel = '';
                final nuevos = _conceptosIngreso;
                if (!conceptoOtro && conceptoSel.isNotEmpty && !nuevos.contains(conceptoSel)) { conceptoOtro = true; }
                if (!conceptoOtro && conceptoSel.isNotEmpty && !nuevos.contains(conceptoSel)) conceptoSel = '';
              }))),
              const SizedBox(width: 8),
              Expanded(child: ChoiceChip(label: const Text('Gasto'), selected: !ingreso, onSelected: (_) => setS(() {
                ingreso = false;
                if (categoriaSel.isNotEmpty && !_categoriasPara(false, actual: categoriaSel).contains(categoriaSel)) categoriaSel = '';
                final nuevos = _conceptosGasto;
                if (!conceptoOtro && conceptoSel.isNotEmpty && !nuevos.contains(conceptoSel)) { conceptoOtro = true; }
              }))),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: conceptoDropdownValue,
              isExpanded: true,
              decoration: InputDecoration(labelText: 'Concepto', border: const OutlineInputBorder(), errorText: errorConcepto),
              items: <DropdownMenuItem<String>>[
                const DropdownMenuItem<String>(value: '', child: Text('Seleccione un concepto')),
                ...conceptos.map((k) => DropdownMenuItem<String>(value: k, child: Text(k))),
                const DropdownMenuItem<String>(value: '__OTRO__', child: Text('Otro (escribir...)')),
              ],
              onChanged: (v) => setS(() {
                if (v == '__OTRO__') {
                  conceptoOtro = true;
                  conceptoSel = c.text.trim();
                } else {
                  conceptoOtro = false;
                  conceptoSel = v ?? '';
                  c.text = conceptoSel;
                  errorConcepto = null;
                }
              }),
            ),
            if (conceptoOtro) ...[
              const SizedBox(height: 10),
              TextField(
                controller: c,
                decoration: const InputDecoration(labelText: 'Concepto personalizado', border: OutlineInputBorder()),
                onChanged: (_) => setS(() => errorConcepto = null),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: m,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Monto ₡', border: const OutlineInputBorder(), errorText: errorMonto, helperText: 'Use coma o punto decimal'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: categoriaSel.isEmpty ? '' : (cats.contains(categoriaSel) ? categoriaSel : ''),
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()),
              items: <DropdownMenuItem<String>>[
                const DropdownMenuItem<String>(value: '', child: Text('Sin categoría')),
                ...cats.map((cat) => DropdownMenuItem<String>(value: cat, child: Text(cat))),
              ],
              onChanged: (v) => setS(() => categoriaSel = v ?? ''),
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(fechaSel == null ? 'Seleccionar fecha' : 'Fecha: ${_fmtFechaCorta(fechaSel!)}'),
              subtitle: (existente != null && existente.fechaISO.isEmpty && existente.fechaDate == null && existente.fecha.isNotEmpty)
                  ? Text('Fecha antigua conservada: ${existente.fecha} (sin año confirmado)')
                  : null,
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: ctx,
                  initialDate: fechaSel ?? DateTime(now.year, now.month, now.day),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                  locale: const Locale('es'),
                );
                if (picked != null) setS(() => fechaSel = DateTime(picked.year, picked.month, picked.day));
              },
            ),
            const SizedBox(height: 10),
            TextField(controller: notaC, decoration: const InputDecoration(labelText: 'Nota (opcional)', border: OutlineInputBorder())),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () {
              final concepto = (conceptoOtro ? c.text.trim() : conceptoSel.trim());
              final monto = _parseMonto(m.text);
              if (concepto.isEmpty) {
                setS(() => errorConcepto = 'Seleccione o escriba un concepto');
                return;
              }
              if (monto.isNaN || monto <= 0) {
                setS(() => errorMonto = 'Ingrese un monto válido mayor a 0');
                return;
              }
              final fechaISO = fechaSel == null ? '' : '${fechaSel!.year.toString().padLeft(4, '0')}-${fechaSel!.month.toString().padLeft(2, '0')}-${fechaSel!.day.toString().padLeft(2, '0')}';
              final fechaMostrar = fechaSel != null ? _fmtFechaCorta(fechaSel!) : (existente?.fecha ?? '');
              Navigator.pop(ctx, Movimiento(
                id: existente?.id,
                concepto: concepto,
                monto: monto,
                esIngreso: ingreso,
                fecha: fechaMostrar,
                categoria: categoriaSel.trim(),
                nota: notaC.text.trim(),
                fechaISO: fechaISO,
              ));
            }, child: const Text('Guardar')),
          ],
        );
      }),
    );
    if (res == null) return;
    if (existente == null) {
      widget.onAdd(res);
    } else if (index != null) {
      widget.onEdit(index, res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final movs = widget.movimientos;
    final mesesDisponibles = <int>{for (var i = 1; i <= 12; i++) i};
    final aniosDisponibles = <int>[for (var y = 2000; y <= 2100; y++) y];
    if (!aniosDisponibles.contains(_anioSel)) _anioSel = DateTime.now().year;

    final categoriasFiltro = <String>{'Todas', ...movs.map((m) => m.categoria.trim()).where((c) => c.isNotEmpty)}.toList();

    final filtrados = <MapEntry<int, Movimiento>>[];
    for (var i = 0; i < movs.length; i++) {
      final mv = movs[i];
      if (_tipoFiltro == 'ingreso' && !mv.esIngreso) continue;
      if (_tipoFiltro == 'gasto' && mv.esIngreso) continue;
      if (_categoriaFiltro != 'Todas' && mv.categoria.trim() != _categoriaFiltro) continue;
      // filtro mes/año: si hay fecha conocida se filtra; si no hay fecha conocida, solo se muestra en modo "Todos los meses" NO (no inventar) => se excluye de mes específico
      if (!_enMesSeleccionado(mv)) continue;
      filtrados.add(MapEntry(i, mv));
    }
    filtrados.sort((a, b) {
      final da = _fechaDe(a.value);
      final db = _fechaDe(b.value);
      if (da != null && db != null) return db.compareTo(da);
      if (da != null) return -1;
      if (db != null) return 1;
      return 0;
    });

    // Resumen mensual seleccionado (solo fechas con año conocido)
    double ingresosMes = 0;
    double gastosMes = 0;
    for (final mv in movs) {
      if (!_enMesSeleccionado(mv)) continue;
      if (mv.esIngreso) ingresosMes += mv.monto; else gastosMes += mv.monto;
    }
    final balanceMes = ingresosMes - gastosMes;

    // Totales generales
    double ingresosTotal = 0;
    double gastosTotal = 0;
    for (final mv in movs) {
      if (mv.esIngreso) ingresosTotal += mv.monto; else gastosTotal += mv.monto;
    }

    final antiguosSinAnio = movs.where((m) => _fechaDe(m) == null).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Dinero')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _mostrarForm(),
        backgroundColor: uvidaGreen,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: uvidaGreen, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Saldo actual', style: TextStyle(color: Colors.white70)),
              Text('₡${widget.saldo.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Ingresos totales: ₡${ingresosTotal.toStringAsFixed(0)}  •  Gastos totales: ₡${gastosTotal.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Expanded(child: DropdownButtonFormField<int>(
                value: _mesSel,
                decoration: const InputDecoration(labelText: 'Mes', border: OutlineInputBorder()),
                items: mesesDisponibles.map((m) => DropdownMenuItem(value: m, child: Text(_fmtMes(m, _anioSel)))).toList(),
                onChanged: (v) => setState(() => _mesSel = v ?? _mesSel),
              )),
              const SizedBox(width: 8),
              Expanded(child: DropdownButtonFormField<int>(
                value: aniosDisponibles.contains(_anioSel) ? _anioSel : aniosDisponibles.last,
                decoration: const InputDecoration(labelText: 'Año', border: OutlineInputBorder()),
                items: aniosDisponibles.map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                onChanged: (v) => setState(() => _anioSel = v ?? _anioSel),
              )),
            ]),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: temaUvida(temaUvidaNotifier.value).cardColor, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Resumen ${_fmtMes(_mesSel, _anioSel)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('Ingresos: ₡${ingresosMes.toStringAsFixed(0)}'),
              Text('Gastos: ₡${gastosMes.toStringAsFixed(0)}'),
              Text('Balance del mes: ₡${balanceMes.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, color: balanceMes >= 0 ? Colors.green : Colors.red)),
              if (antiguosSinAnio > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Hay $antiguosSinAnio movimiento(s) antiguo(s) sin año confirmado. Se conservan, pero no se asignan a un mes inventado.', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(label: const Text('Todos'), selected: _tipoFiltro == 'todos', onSelected: (_) => setState(() => _tipoFiltro = 'todos')),
              ChoiceChip(label: const Text('Ingresos'), selected: _tipoFiltro == 'ingreso', onSelected: (_) => setState(() => _tipoFiltro = 'ingreso')),
              ChoiceChip(label: const Text('Gastos'), selected: _tipoFiltro == 'gasto', onSelected: (_) => setState(() => _tipoFiltro = 'gasto')),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: DropdownButtonFormField<String>(
              value: categoriasFiltro.contains(_categoriaFiltro) ? _categoriaFiltro : 'Todas',
              decoration: const InputDecoration(labelText: 'Filtrar por categoría', border: OutlineInputBorder()),
              items: categoriasFiltro.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _categoriaFiltro = v ?? 'Todas'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Text('Historial del mes seleccionado', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          if (filtrados.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No hay movimientos para este filtro/mes.\nLos movimientos antiguos sin año se conservan y aparecen en los datos, pero no se asignan a un mes inventado.', textAlign: TextAlign.center)),
            )
          else
            ...filtrados.map((entry) {
              final i = entry.key;
              final mv = entry.value;
              final color = mv.esIngreso ? Colors.green : Colors.red;
              final detalles = <String>[
                _labelFecha(mv),
                if (mv.categoria.trim().isNotEmpty) mv.categoria.trim(),
                if (mv.nota.trim().isNotEmpty) mv.nota.trim(),
              ];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: color.withOpacity(0.15),
                        child: Icon(mv.esIngreso ? Icons.arrow_upward : Icons.arrow_downward, color: color, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(mv.concepto, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(detalles.join(' • '), style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.72))),
                      ])),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: Text('${mv.esIngreso ? '+' : '-'}₡${mv.monto.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color))),
                      IconButton(tooltip: 'Editar', icon: const Icon(Icons.edit_outlined, color: Colors.blue), onPressed: () => _mostrarForm(existente: mv, index: i)),
                      IconButton(tooltip: 'Eliminar', icon: const Icon(Icons.delete_outline), onPressed: () => widget.onDelete(i)),
                    ]),
                  ]),
                ),
              );
            }),
          if (antiguosSinAnio > 0) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text('Registros antiguos (sin año confirmado)', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            ...movs.asMap().entries.where((e) => _fechaDe(e.value) == null).map((entry) {
              final i = entry.key;
              final mv = entry.value;
              final detalles = <String>[_labelFecha(mv), if (mv.categoria.isNotEmpty) mv.categoria, if (mv.nota.isNotEmpty) mv.nota];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const CircleAvatar(radius: 20, child: Icon(Icons.history, size: 20)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(mv.concepto, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(detalles.join(' • '), style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.72))),
                      ])),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: Text('${mv.esIngreso ? '+' : '-'}₡${mv.monto.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                      IconButton(tooltip: 'Editar', icon: const Icon(Icons.edit_outlined, color: Colors.blue), onPressed: () => _mostrarForm(existente: mv, index: i)),
                      IconButton(tooltip: 'Eliminar', icon: const Icon(Icons.delete_outline), onPressed: () => widget.onDelete(i)),
                    ]),
                  ]),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
// ================= COMPRAS =================
class ComprasPage extends StatelessWidget {
  final List<Compra> compras;
  final Function(Compra) onAdd;
  final Function(int) onToggle;
  final Function(int) onDelete;
  final Function(int, Compra) onEdit;
  const ComprasPage({super.key, required this.compras, required this.onAdd, required this.onToggle, required this.onDelete, required this.onEdit});

  double _parseNum(String v) => double.tryParse(v.trim().replaceAll(',', '.')) ?? 0;

  String _fmtFecha(String iso) {
    if (iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso).toLocal();
      final mm = d.minute.toString().padLeft(2, '0');
      final hh = d.hour.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} $hh:$mm';
    } catch (_) {
      return iso;
    }
  }

  Future<Compra?> _form(BuildContext context, {Compra? existente, String codigoInicial = '', String nombreInicial = ''}) async {
    final nombreC = TextEditingController(text: existente?.nombre ?? nombreInicial);
    final cantidadC = TextEditingController(text: ((existente?.cantidad ?? 1) % 1 == 0) ? (existente?.cantidad ?? 1).toStringAsFixed(0) : (existente?.cantidad ?? 1).toString());
    final unidadC = TextEditingController(text: existente?.unidad ?? '');
    final precioC = TextEditingController(text: ((existente?.precio ?? 0) == 0) ? '' : ((existente?.precio ?? 0) % 1 == 0 ? (existente!.precio).toStringAsFixed(0) : (existente?.precio ?? 0).toString()));
    final notaC = TextEditingController(text: existente?.nota ?? '');
    final codigoC = TextEditingController(text: existente?.codigo ?? codigoInicial);
    const categorias = <String>[
      'Canasta básica',
      'Abarrotes',
      'Lácteos',
      'Carnes y embutidos',
      'Frutas y verduras',
      'Bebidas',
      'Limpieza',
      'Higiene personal',
      'Panadería',
      'Mascotas',
      'Otros',
    ];
    String categoriaSel = (existente?.categoria ?? '').trim();
    final opcionesCategoria = <String>['', ...categorias];
    if (categoriaSel.isNotEmpty && !opcionesCategoria.contains(categoriaSel)) {
      opcionesCategoria.insert(1, categoriaSel); // conserva categoría antigua/custom
    }
    return showDialog<Compra>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existente == null ? 'Agregar producto' : 'Editar producto'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (codigoC.text.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Align(alignment: Alignment.centerLeft, child: Text('Código: ${codigoC.text.trim()}', style: const TextStyle(fontWeight: FontWeight.bold))),
                ),
              TextField(controller: nombreC, autofocus: true, decoration: const InputDecoration(labelText: 'Producto', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: cantidadC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Cantidad', border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: unidadC, decoration: const InputDecoration(labelText: 'Unidad (kg, unid)', border: OutlineInputBorder()))),
              ]),
              const SizedBox(height: 10),
              TextField(controller: precioC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Precio estimado (₡)', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: categoriaSel,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()),
                items: opcionesCategoria.map((c) => DropdownMenuItem<String>(
                  value: c,
                  child: Text(c.isEmpty ? 'Sin categoría' : c),
                )).toList(),
                onChanged: (v) => setS(() => categoriaSel = v ?? ''),
              ),
              const SizedBox(height: 10),
              TextField(controller: notaC, decoration: const InputDecoration(labelText: 'Nota', border: OutlineInputBorder())),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () {
              final nombre = nombreC.text.trim();
              if (nombre.isEmpty) return;
              final cantidad = _parseNum(cantidadC.text);
              final precio = _parseNum(precioC.text);
              Navigator.pop(ctx, Compra(
                id: existente?.id,
                nombre: nombre,
                codigo: codigoC.text.trim(),
                comprado: existente?.comprado ?? false,
                cantidad: cantidad <= 0 ? 1 : cantidad,
                unidad: unidadC.text.trim(),
                precio: precio < 0 ? 0 : precio,
                categoria: categoriaSel.trim(),
                nota: notaC.text.trim(),
                fechaCreacion: (existente?.fechaCreacion.isNotEmpty == true) ? existente!.fechaCreacion : DateTime.now().toIso8601String(),
                compradoEn: existente?.compradoEn ?? '',
              ));
            }, child: const Text('Guardar')),
          ],
        ),
      ),
    );
  }

  Future<void> _escanear(BuildContext context) async {
    final codigo = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScanPage(titulo: 'Escanear Producto')));
    if (codigo == null || codigo.isEmpty) return;
    if (!context.mounted) return;
    final res = await _form(context, codigoInicial: codigo, nombreInicial: 'Producto $codigo');
    if (res != null) onAdd(res);
  }

  Future<void> _agregarManual(BuildContext context) async {
    final res = await _form(context);
    if (res != null) onAdd(res);
  }

  Future<void> _editar(BuildContext context, int i) async {
    final res = await _form(context, existente: compras[i]);
    if (res != null) onEdit(i, res);
  }

  Widget _tile(BuildContext context, Compra cp, int originalIndex) {
    final detalles = <String>[
      if (cp.cantidad != 1 || cp.unidad.isNotEmpty) 'Cant: ${cp.cantidad % 1 == 0 ? cp.cantidad.toStringAsFixed(0) : cp.cantidad.toString()}${cp.unidad.isNotEmpty ? ' ${cp.unidad}' : ''}',
      if (cp.precio > 0) '₡${cp.precio.toStringAsFixed(0)} (total ₡${cp.totalEstimado.toStringAsFixed(0)})',
      if (cp.categoria.isNotEmpty) cp.categoria,
      if (cp.codigo.isNotEmpty) 'Código: ${cp.codigo}',
      if (cp.nota.isNotEmpty) 'Nota: ${cp.nota}',
      if (cp.comprado && cp.compradoEn.isNotEmpty) 'Comprado: ${_fmtFecha(cp.compradoEn)}',
    ];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: CheckboxListTile(
        value: cp.comprado,
        onChanged: (_) => onToggle(originalIndex),
        title: Text(cp.nombre, style: TextStyle(decoration: cp.comprado ? TextDecoration.lineThrough : null)),
        subtitle: detalles.isEmpty ? null : Text(detalles.join(' • ')),
        secondary: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editar(context, originalIndex)),
          IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => onDelete(originalIndex)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendientes = <int>[];
    final comprados = <int>[];
    for (var i = 0; i < compras.length; i++) {
      (compras[i].comprado ? comprados : pendientes).add(i);
    }
    double total(List<int> idxs) => idxs.fold(0.0, (s, i) => s + compras[i].totalEstimado);

    Widget lista(List<int> idxs, {required bool vacioComprados}) {
      if (idxs.isEmpty) {
        return Center(child: Text(vacioComprados ? 'No hay compras en historial.' : 'Lista vacía.\nToque + para agregar o escanear.', textAlign: TextAlign.center));
      }
      return ListView(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text('Total estimado: ₡${total(idxs).toStringAsFixed(0)}  •  Productos: ${idxs.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        ...idxs.map((i) => _tile(context, compras[i], i)),
        const SizedBox(height: 80),
      ]);
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Compras'),
          actions: [IconButton(icon: const Icon(Icons.qr_code_scanner), tooltip: 'Escanear producto', onPressed: () => _escanear(context))],
          bottom: TabBar(tabs: [Tab(text: 'Pendientes (${pendientes.length})'), Tab(text: 'Comprados (${comprados.length})')]),
        ),
        floatingActionButton: Column(mainAxisSize: MainAxisSize.min, children: [
          FloatingActionButton(heroTag: 'scan_compra', onPressed: () => _escanear(context), backgroundColor: Colors.blue, foregroundColor: Colors.white, tooltip: 'Escanear producto', child: const Icon(Icons.qr_code_scanner)),
          const SizedBox(height: 10),
          FloatingActionButton(heroTag: 'add_compra', onPressed: () => _agregarManual(context), backgroundColor: Colors.orange, foregroundColor: Colors.white, child: const Icon(Icons.add)),
        ]),
        body: TabBarView(children: [
          lista(pendientes, vacioComprados: false),
          lista(comprados, vacioComprados: true),
        ]),
      ),
    );
  }
}

// ================= CITAS 2.0 - CORREGIDO =================
class CitasPage extends StatelessWidget {
  final List<Cita> citas;
  final Function(Cita) onAdd;
  final Function(int) onDelete;
  final Function(int, Cita) onEdit;
  const CitasPage({super.key, required this.citas, required this.onAdd, required this.onDelete, required this.onEdit});

  static const Map<int, String> _opcionesMinutos = {
    0: 'Sin recordatorio',
    30: '30 minutos antes',
    60: '1 hora antes',
    120: '2 horas antes',
    1440: '1 día antes',
    2880: '2 días antes',
  };

  String _labelEstado(String estado) {
    switch (estado) {
      case 'realizada':
        return 'Realizada';
      case 'cancelada':
        return 'Cancelada';
      default:
        return 'Pendiente';
    }
  }

  Color _colorEstado(String estado) {
    switch (estado) {
      case 'realizada':
        return Colors.green;
      case 'cancelada':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  Future<Cita?> _mostrarFormulario(BuildContext context, {Cita? existente}) async {
    final doctorC = TextEditingController(text: existente?.doctor ?? existente?.titulo ?? '');
    final motivoC = TextEditingController(text: existente?.motivo ?? '');
    final especialidadC = TextEditingController(text: existente?.especialidad ?? '');
    final lugarC = TextEditingController(text: existente?.lugar ?? '');
    String tipoLugar = existente?.tipoLugar ?? 'EBAIS';
    String estado = existente?.estado ?? 'pendiente';
    bool recordatorioActivo = existente?.recordatorioActivo ?? false;
    int minutosAntes = existente?.minutosAntes ?? 60;
    if (!_opcionesMinutos.containsKey(minutosAntes)) minutosAntes = 60;
    DateTime? fechaSel;
    TimeOfDay? horaSel;
    if (existente != null && existente.fechaISO.isNotEmpty) {
      try { fechaSel = DateTime.parse(existente.fechaISO); } catch (_) {}
    }
    if (existente != null && existente.hora.isNotEmpty) {
      final parsed = MedicationNotificationService.parseHora(existente.hora);
      if (parsed != null) horaSel = TimeOfDay(hour: parsed.$1, minute: parsed.$2);
    }

    return showDialog<Cita>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) {
          final f = fechaSel;
          final h = horaSel;
          final textoFecha = f == null ? 'Elegir fecha' : 'Fecha: ${f.day}/${f.month}/${f.year}';
          final textoHora = h == null ? 'Elegir hora' : 'Hora: ${_formatoHoraAmPm(h)} (24h ${MedicationNotificationService.formatHora(h.hour, h.minute)})';
          return AlertDialog(
            title: Text(existente == null ? 'Nueva Cita' : 'Editar Cita'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: doctorC, decoration: const InputDecoration(labelText: 'Nombre del doctor Ej: Ligia Sancho Brenes', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: especialidadC, decoration: const InputDecoration(labelText: 'Especialidad Ej: Medicina general', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: motivoC, decoration: const InputDecoration(labelText: 'Motivo Ej: Control diabetes', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                const Align(alignment: Alignment.centerLeft, child: Text('¿Dónde es la cita?', style: TextStyle(fontWeight: FontWeight.bold))),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: tipoLugar,
                  items: const [
                    DropdownMenuItem(value: 'EBAIS', child: Text('EBAIS')),
                    DropdownMenuItem(value: 'CLINICA', child: Text('CLINICA')),
                    DropdownMenuItem(value: 'HOSPITAL', child: Text('HOSPITAL')),
                  ],
                  onChanged: (v) { if (v != null) setS(() => tipoLugar = v); },
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(controller: lugarC, decoration: const InputDecoration(labelText: 'Nombre del lugar Ej: Hospital San Carlos', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                ListTile(leading: const Icon(Icons.calendar_today), title: Text(textoFecha), trailing: const Icon(Icons.arrow_forward_ios, size: 14), onTap: () async {
                  final d = await showDatePicker(context: ctx, initialDate: f ?? DateTime.now(), firstDate: DateTime(2024), lastDate: DateTime(2035), locale: const Locale('es'));
                  if (d != null) setS(() => fechaSel = d);
                }),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: Text(textoHora),
                  subtitle: h == null ? const Text('Seleccione AM o PM') : Text('Vista previa: ${_formatoHoraAmPm(h)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: ctx,
                      initialTime: h ?? const TimeOfDay(hour: 9, minute: 0),
                      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false), child: child!),
                    );
                    if (t != null) setS(() => horaSel = t);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: estado,
                  items: const [
                    DropdownMenuItem(value: 'pendiente', child: Text('Pendiente')),
                    DropdownMenuItem(value: 'realizada', child: Text('Realizada')),
                    DropdownMenuItem(value: 'cancelada', child: Text('Cancelada')),
                  ],
                  onChanged: (v) { if (v != null) setS(() => estado = v); },
                  decoration: const InputDecoration(labelText: 'Estado de la cita', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Recordatorio de cita'),
                  subtitle: Text(AppointmentNotificationService.instance.supportsReminders ? 'Aviso local en este dispositivo' : 'No disponible en esta plataforma'),
                  value: recordatorioActivo,
                  onChanged: (v) => setS(() => recordatorioActivo = v),
                ),
                DropdownButtonFormField<int>(
                  value: minutosAntes,
                  items: _opcionesMinutos.entries.where((e) => e.key != 0).map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                  onChanged: (v) { if (v != null) setS(() => minutosAntes = v); },
                  decoration: const InputDecoration(labelText: 'Anticipación', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                const Text('Al guardar, el recordatorio se programa localmente. El botón naranja permite pasar la cita a Google Calendar.', style: TextStyle(fontSize: 12, color: Colors.grey)),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () {
                  if (doctorC.text.trim().isEmpty) return;
                  if (recordatorioActivo && (fechaSel == null || horaSel == null)) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Para activar recordatorio, elija fecha y hora.')));
                    return;
                  }
                  final f2 = fechaSel;
                  final h2 = horaSel;
                  String fechaTxt = '';
                  String fechaISO = '';
                  String horaTxt = '';
                  if (f2 != null) { fechaISO = f2.toIso8601String(); fechaTxt = '${f2.day}/${f2.month}/${f2.year}'; }
                  if (h2 != null) { horaTxt = MedicationNotificationService.formatHora(h2.hour, h2.minute); if (fechaTxt.isNotEmpty) fechaTxt += ' - ${_formatoHoraAmPm(h2)}'; }
                  Navigator.pop(ctx, Cita(
                    id: existente?.id,
                    titulo: doctorC.text.trim(),
                    fecha: fechaTxt.isNotEmpty ? fechaTxt : (existente?.fecha ?? ''),
                    lugar: lugarC.text.trim(),
                    tipoLugar: tipoLugar,
                    doctor: doctorC.text.trim(),
                    motivo: motivoC.text.trim(),
                    fechaISO: fechaISO,
                    hora: horaTxt,
                    especialidad: especialidadC.text.trim(),
                    estado: estado,
                    recordatorioActivo: recordatorioActivo,
                    minutosAntes: minutosAntes,
                  ));
                },
                child: Text(existente == null ? 'Guardar' : 'Guardar cambios'),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _esProxima(Cita c) {
    if (c.estado == 'realizada' || c.estado == 'cancelada') return false;
    final dt = c.fechaHoraDateTime;
    if (dt == null) return true;
    return dt.isAfter(DateTime.now().subtract(const Duration(hours: 12)));
  }

  Future<void> _guardarCita(BuildContext context, {Cita? existente}) async {
    final res = await _mostrarFormulario(context, existente: existente);
    if (res == null) return;
    AppointmentNotificationResult? notif;
    if (existente == null) {
      onAdd(res);
      notif = await AppointmentNotificationService.instance.syncAppointment(
        id: res.id, titulo: res.tituloMostrar, lugar: res.lugar, fechaHora: res.fechaHoraDateTime,
        recordatorioActivo: res.recordatorioActivo, minutosAntes: res.minutosAntes, estado: res.estado,
      );
    } else {
      final idx = citas.indexWhere((x) => x.id == existente.id);
      if (idx >= 0) {
        onEdit(idx, res);
        notif = await AppointmentNotificationService.instance.syncAppointment(
          id: res.id, titulo: res.tituloMostrar, lugar: res.lugar, fechaHora: res.fechaHoraDateTime,
          recordatorioActivo: res.recordatorioActivo, minutosAntes: res.minutosAntes, estado: res.estado,
        );
      }
    }
    if (notif != null && context.mounted && notif.message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(notif.ok ? notif.message : 'Recordatorio de cita: ${notif.message}')));
    }
  }

  Future<void> _eliminarCita(BuildContext context, Cita cita) async {
    final idx = citas.indexWhere((x) => x.id == cita.id);
    if (idx < 0) return;
    await AppointmentNotificationService.instance.cancelForAppointment(cita.id);
    onDelete(idx);
  }

  Widget _buildCitaCard(BuildContext context, Cita ct) {
    final estadoColor = _colorEstado(ct.estado);
    final recordatorio = ct.recordatorioActivo
        ? '🔔 ${_opcionesMinutos[ct.minutosAntes] ?? '${ct.minutosAntes} min antes'}'
        : 'Sin recordatorio';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(backgroundColor: estadoColor.withOpacity(0.2), child: Icon(Icons.calendar_today, color: estadoColor)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ct.tituloMostrar, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              Text('${ct.tipoLugar} • ${ct.fechaMostrar}', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8))),
            ])),
          ]),
          const SizedBox(height: 10),
          if (ct.lugar.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('Lugar: ${ct.lugar}')),
          if (ct.motivo.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('Motivo: ${ct.motivo}')),
          Wrap(spacing: 8, runSpacing: 6, children: [
            _InfoChip(icon: Icons.info_outline, label: 'Estado: ${_labelEstado(ct.estado)}'),
            _InfoChip(icon: Icons.notifications_none, label: recordatorio),
          ]),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.end, spacing: 4, runSpacing: 4, children: [
            TextButton.icon(onPressed: () => abrirCitaEnCalendario(ct), icon: const Icon(Icons.calendar_month, color: Colors.orange, size: 18), label: const Text('Calendario')),
            TextButton.icon(onPressed: () => _guardarCita(context, existente: ct), icon: const Icon(Icons.edit_outlined, color: Colors.blue, size: 18), label: const Text('Editar')),
            TextButton.icon(onPressed: () => launchUrl(Uri.parse('tel:911')), icon: const Icon(Icons.phone, color: Colors.green, size: 18), label: const Text('Llamar')),
            TextButton.icon(onPressed: () => _eliminarCita(context, ct), icon: const Icon(Icons.delete_outline, size: 18), label: const Text('Eliminar')),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final proximas = citas.where(_esProxima).toList()..sort((a, b) => (a.fechaHoraDateTime ?? DateTime(2100)).compareTo(b.fechaHoraDateTime ?? DateTime(2100)));
    final anteriores = citas.where((c) => !_esProxima(c)).toList()..sort((a, b) => (b.fechaHoraDateTime ?? DateTime(1900)).compareTo(a.fechaHoraDateTime ?? DateTime(1900)));
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Citas'),
          actions: [IconButton(icon: const Icon(Icons.calendar_month), tooltip: 'Abrir Calendario de Google', onPressed: () => launchUrl(Uri.parse('https://calendar.google.com/'), mode: LaunchMode.externalApplication))],
          bottom: TabBar(tabs: [Tab(text: 'Próximas (${proximas.length})'), Tab(text: 'Anteriores (${anteriores.length})')]),
        ),
        floatingActionButton: FloatingActionButton(onPressed: () => _guardarCita(context), backgroundColor: Colors.purple, foregroundColor: Colors.white, child: const Icon(Icons.add)),
        body: citas.isEmpty
            ? const Center(child: Text('Sin citas agendadas.\nToque + para agregar.\nLas citas de EDUS se copian aquí a mano, porque EDUS no permite conexión automática.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16)))
            : TabBarView(children: [
                proximas.isEmpty ? const Center(child: Text('No hay citas próximas.')) : ListView(children: proximas.map((c) => _buildCitaCard(context, c)).toList()),
                anteriores.isEmpty ? const Center(child: Text('No hay citas anteriores.')) : ListView(children: anteriores.map((c) => _buildCitaCard(context, c)).toList()),
              ]),
      ),
    );
  }
}

// ================= PERFIL =================
class PerfilPage extends StatelessWidget {
  final String nombre;
  final String emergencia;
  final String correo;
  final String? fotoPath;
  final VoidCallback onEditarNombre;
  final VoidCallback onCambiarEmergencia;
  final VoidCallback onCambiarFoto;
  final VoidCallback onCambiarCorreo;
  const PerfilPage({super.key, required this.nombre, required this.emergencia, required this.correo, required this.fotoPath, required this.onEditarNombre, required this.onCambiarEmergencia, required this.onCambiarFoto, required this.onCambiarCorreo});

  @override
  Widget build(BuildContext context) {
    final bool esClaro = temaUvidaNotifier.value == 2 || temaUvidaNotifier.value == 10;
    final Color colorCorreo = esClaro ? const Color(0xFF0B3D91) : Colors.white;
    final width = MediaQuery.of(context).size.width;
    final maxW = width >= 900 ? 700.0 : double.infinity;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil'), actions: [
        PopupMenuButton<String>(
          tooltip: 'Menú',
          icon: const Icon(Icons.more_vert),
          onSelected: (v) async {
            if (v == 'tema') mostrarTemasUvida(context);
            if (v == 'acerca') mostrarAcercaDeUvida(context);
            if (v == 'salir') {
              final confirmar = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Cerrar sesión'),
                  content: const Text('¿Desea cerrar la sesión de esta cuenta en UVIDA? Sus datos no se eliminarán.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancelar')),
                    FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Cerrar sesión')),
                  ],
                ),
              );
              if (confirmar == true) {
                await FirebaseAuth.instance.signOut();
              }
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'tema', child: Text('Apariencia / Tema')),
            PopupMenuItem(value: 'acerca', child: Text('Acerca de...')),
            PopupMenuDivider(),
            PopupMenuItem(value: 'salir', child: Row(children: [Icon(Icons.logout, color: Colors.orange), SizedBox(width: 10), Text('Cerrar sesión')])),
          ],
        ),
      ]),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(
                  child: GestureDetector(
                    onTap: onCambiarFoto,
                    child: Stack(children: [
                      CircleAvatar(radius: 55, backgroundImage: fotoPath != null ? FileImage(File(fotoPath!)) : null, child: fotoPath == null ? const Icon(Icons.person, size: 55) : null),
                      Positioned(bottom: 0, right: 0, child: Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: uvidaGreen, shape: BoxShape.circle), child: const Icon(Icons.camera_alt, color: Colors.white, size: 18))),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Toca la foto para cambiarla', style: TextStyle(color: Colors.grey, fontSize: 12), textAlign: TextAlign.center),
                const SizedBox(height: 14),
                Text(nombre, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                const Text('UVIDA - Unidad de Vida y Salud', textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(correo.isEmpty ? 'Sin correo agregado' : correo, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colorCorreo), textAlign: TextAlign.center),
                const SizedBox(height: 20),
                OutlinedButton.icon(onPressed: onCambiarCorreo, icon: const Icon(Icons.email_outlined), label: Text(correo.isEmpty ? 'Agregar mi correo' : 'Cambiar mi correo')),
                const SizedBox(height: 12),
                FilledButton.icon(onPressed: onCambiarFoto, icon: const Icon(Icons.photo_camera_outlined), label: const Text('Cambiar foto de perfil'), style: FilledButton.styleFrom(backgroundColor: uvidaBlue, foregroundColor: Colors.white, minimumSize: const Size(0, 48))),
                const SizedBox(height: 12),
                FilledButton.icon(onPressed: onEditarNombre, icon: const Icon(Icons.edit_outlined), label: const Text('Cambiar mi nombre'), style: FilledButton.styleFrom(backgroundColor: uvidaGreen, foregroundColor: Colors.white, minimumSize: const Size(0, 48))),
                const SizedBox(height: 12),
                FilledButton.icon(onPressed: onCambiarEmergencia, icon: const Icon(Icons.emergency_outlined), label: Text('Emergencia: $emergencia', maxLines: 2, overflow: TextOverflow.ellipsis), style: FilledButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, minimumSize: const Size(0, 48))),
                const SizedBox(height: 8),
                const Text('Toca el botón de emergencia para cambiar el número.', style: TextStyle(color: Colors.grey, fontSize: 12), textAlign: TextAlign.center),
                const SizedBox(height: 28),
                OutlinedButton.icon(
                  onPressed: () => eliminarCuentaUvida(context, correo),
                  icon: const Icon(Icons.delete_forever_outlined, color: Colors.red),
                  label: const Text('Eliminar mi cuenta', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), side: const BorderSide(color: Colors.red)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
// ================= LOGIN UVIDA - FIREBASE =================
class PantallaLogin extends StatefulWidget {
  final Widget app;
  const PantallaLogin({super.key, required this.app});
  @override State<PantallaLogin> createState() => _PantallaLoginState();
}
class _PantallaLoginState extends State<PantallaLogin> {
  final correoC = TextEditingController();
  final claveC = TextEditingController();
  bool registrando = false;
  String error = '';
  bool cargando = false;
  bool _mostrarClave = false;
  Future<void> _entrar() async {
    if (correoC.text.trim().isEmpty || claveC.text.trim().length < 6) {
      setState(() => error = 'Ponga un correo válido y clave de mínimo 6 letras.');
      return;
    }
    setState(() { cargando = true; error = ''; });
    try {
      if (registrando) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: correoC.text.trim(), password: claveC.text.trim());
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: correoC.text.trim(), password: claveC.text.trim());
      }
    } catch (e) {
      setState(() => error = 'No se pudo entrar. Si es primera vez, toque "No tengo cuenta, Registrarme".');
    }
    setState(() => cargando = false);
  }

  Future<String?> _mostrarDialogoRecuperarContrasena(BuildContext context) async {
    final ctrl = TextEditingController();
    final focusNode = FocusNode();
    focusNode.requestFocus();
    return await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Recuperar contraseña'),
        content: TextField(controller: ctrl, focusNode: focusNode, autofocus: true, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo electrónico')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('Enviar')),
        ],
      ),
    );
  }
  @override Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (c, snap) {
        _logDart('Login authStateChanges: connection=${snap.connectionState} hasData=${snap.hasData} hasError=${snap.hasError} error=${snap.error}');
        if (snap.connectionState == ConnectionState.waiting) {
          return const MaterialApp(home: Scaffold(body: Center(child: CircularProgressIndicator())));
        }
        if (snap.hasData) return widget.app;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: const Color(0xFF0A1628),
            body: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const SizedBox(height: 80),
              const Text('UVIDA', style: TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Entre con su correo para sincronizar en todos sus dispositivos', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 28),
              TextField(controller: correoC, keyboardType: TextInputType.emailAddress, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Correo', labelStyle: TextStyle(color: Colors.white70), enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white54)), focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white)))),
              const SizedBox(height: 12),
              TextField(controller: claveC, obscureText: !_mostrarClave, style: const TextStyle(color: Colors.white), decoration: InputDecoration(
      labelText: 'Contraseña (mínimo 6 letras)',
      labelStyle: const TextStyle(color: Colors.white70),
      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white54)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white)),
      suffixIcon: _mostrarClave
          ? IconButton(icon: const Icon(Icons.visibility_off, color: Colors.white70), onPressed: () => setState(() => _mostrarClave = false))
          : IconButton(icon: const Icon(Icons.visibility, color: Colors.white70), onPressed: () => setState(() => _mostrarClave = true)),
    ),),
              if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent))),
              const SizedBox(height: 20),
              cargando ? const CircularProgressIndicator(color: Colors.white) : ElevatedButton(onPressed: _entrar, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00A651), minimumSize: const Size(double.infinity, 50)), child: Text(registrando ? 'REGISTRARME' : 'ENTRAR', style: const TextStyle(color: Colors.white, fontSize: 16))),
              TextButton(onPressed: () async {
                  if (!context.mounted) return;
                  final email = await _mostrarDialogoRecuperarContrasena(context);
                  if (email == null || !context.mounted || email.isEmpty) return;
                  try {
                  await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                  if (!context.mounted) return;
                  await showDialog<void>(
                    context: context,
                    barrierDismissible: true,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Correo enviado'),
                      content: Text('Se ha enviado un enlace para restablecer la contraseña a la dirección $email. Revise su bandeja de entrada.'),
                      actions: [TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Aceptar'))],
                    ),
                  );
                } on FirebaseAuthException catch (e) {
                  if (!context.mounted) return;
                  String msg;
                  switch (e.code) {
                    case 'invalid-email':
                      msg = 'El formato del correo no es válido.';
                      break;
                    case 'user-not-found':
                      msg = 'No existe una cuenta con este correo. Verifique la dirección e intente de nuevo.';
                      break;
                    case 'too-many-requests':
                      msg = 'Demasiados intentos fallidos. Intente más tarde.';
                      break;
                    default:
                      msg = 'Error: ${e.message}';
                  }
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error inesperado al enviar el enlace.')));
                }
              }, child: const Text('¿Olvidaste tu contraseña?')),
              TextButton(onPressed: () => setState(() { registrando = !registrando; error = ''; }), child: Text(registrando ? 'Ya tengo cuenta, Entrar' : 'No tengo cuenta, Registrarme', style: const TextStyle(color: Colors.white))),
            ])),
          ),
        );
      },
    );
  }
}




Future<void> eliminarCuentaUvida(BuildContext context, String email) async {
  final auth = FirebaseAuth.instance;
  User? user = auth.currentUser;
  if (user == null || user.uid.isEmpty) return;
  final uid = user.uid;
  final correoCuenta = (user.email ?? email).trim();
  if (correoCuenta.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se encontró el correo de la cuenta.')),
    );
    return;
  }

  final passwordController = TextEditingController();
  bool mostrarContrasena = false;
  final password = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Verificar identidad'),
        content: TextField(
          controller: passwordController,
          autofocus: true,
          obscureText: !mostrarContrasena,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: 'Contraseña actual',
            suffixIcon: IconButton(
              tooltip: mostrarContrasena ? 'Ocultar contraseña' : 'Mostrar contraseña',
              icon: Icon(mostrarContrasena ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setDialogState(() => mostrarContrasena = !mostrarContrasena),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(passwordController.text),
            child: const Text('Continuar'),
          ),
        ],
      ),
    ),
  );
  passwordController.dispose();
  if (password == null) return;
  if (password.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Debe escribir su contraseña actual.')),
    );
    return;
  }

  try {
    final credential = EmailAuthProvider.credential(
      email: correoCuenta,
      password: password,
    );
    if (Platform.isWindows) {
      // En Windows, reauthenticateWithCredential puede devolver unknown-error.
      // Validar las credenciales con el inicio de sesión normal y confirmar el UID.
      final resultado = await auth.signInWithEmailAndPassword(
        email: correoCuenta,
        password: password,
      );
      if (resultado.user == null || resultado.user!.uid != uid) {
        throw FirebaseAuthException(
          code: 'user-mismatch',
          message: 'Las credenciales no corresponden a la cuenta que está abierta.',
        );
      }
      user = resultado.user;
    } else {
      await user!.reauthenticateWithCredential(credential);
    }
  } on FirebaseAuthException catch (e) {
    if (!context.mounted) return;
    final mensaje = e.code == 'wrong-password' || e.code == 'invalid-credential'
        ? 'La contraseña no es correcta. No se eliminó la cuenta.'
        : 'Firebase no pudo verificar la identidad. Código: ${e.code}. ${e.message ?? ''}';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('No se pudo verificar la identidad'),
        content: SelectableText(mensaje),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
    return;
  } catch (e) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Error al verificar la identidad'),
        content: SelectableText('No se eliminó la cuenta. Detalle: $e'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
    return;
  }

  if (!context.mounted) return;
  final confirmar = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Eliminar cuenta definitivamente'),
      content: const Text(
        'Esta acción es permanente. Se eliminarán su cuenta de acceso y los datos asociados a ella en UVIDA (registros de salud, medicamentos, insulina, dinero, compras, citas y perfil). No se puede deshacer. ¿Desea continuar?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Eliminar definitivamente'),
        ),
      ],
    ),
  );
  if (confirmar != true || !context.mounted) return;

  // Mostrar progreso y evitar dobles pulsaciones durante la eliminación.
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [CircularProgressIndicator(), SizedBox(width: 20), Expanded(child: Text('Eliminando cuenta y datos...'))],
        ),
      ),
    ),
  );

  try {
    // El método existente elimina los documentos remotos del UID actual.
    await UvidaCloudSync(uid).deleteAllUserData();

    // Eliminar los datos locales pertenecientes exclusivamente a este UID.
    final prefs = await SharedPreferences.getInstance();
    final prefKeys = prefs.getKeys().where((key) => key.startsWith('uvida_user_${uid}_')).toList();
    for (final key in prefKeys) {
      await prefs.remove(key);
    }

    // Eliminar la foto local de este usuario, si existe.
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final photo = File('${appDir.path}${Platform.pathSeparator}uvida_profile_photos${Platform.pathSeparator}$uid.jpg');
      if (await photo.exists()) await photo.delete();
    } catch (e) {
      debugPrint('No se pudo borrar la foto local de UVIDA: $e');
    }

    // Requiere la reautenticación recién realizada; esto sí elimina Firebase Auth.
    await user!.delete();

    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // cerrar progreso
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('La cuenta y sus datos fueron eliminados.')),
    );
  } on FirebaseAuthException catch (e) {
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    final mensaje = e.code == 'requires-recent-login'
        ? 'Por seguridad, vuelva a iniciar sesión e intente eliminar la cuenta otra vez.'
        : 'No se pudo eliminar la cuenta: ${e.message ?? e.code}';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  } catch (e) {
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No se pudo completar la eliminación. La cuenta de acceso se conservó. Detalle: $e')),
    );
  }
}
