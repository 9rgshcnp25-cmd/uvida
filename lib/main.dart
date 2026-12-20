import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart'; import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'cloud_sync_service.dart';

File? _dartLogFile;

void _logDart(String message, [Object? error, StackTrace? stack]) {
  try {
    final base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    final dir = Directory('$base\\UVIDA\\logs');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    _dartLogFile ??= File('${dir.path}\\dart_startup.log');
    final ts = DateTime.now().toIso8601String();
    final buffer = StringBuffer('[$ts] $message\n');
    if (error != null) buffer.writeln('ERROR: $error');
    if (stack != null) buffer.writeln(stack.toString());
    _dartLogFile!.writeAsStringSync(buffer.toString(), mode: FileMode.append, flush: true);
  } catch (_) {
    // Never crash because of logging.
  }
}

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
  return ThemeData(useMaterial3: true, brightness: b, scaffoldBackgroundColor: bg, cardColor: card, colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: b), appBarTheme: AppBarTheme(backgroundColor: bg, foregroundColor: b==Brightness.dark?Colors.white:Colors.black));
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
class Medicamento implements _UvidaRecord { @override String id; String nombre; String dosis; String hora; String codigo; bool tomado; Medicamento({ String? id, required this.nombre, required this.dosis, required this.hora, this.codigo = '', this.tomado = false, }) : id = id ?? _newRecordId(); @override Map<String,dynamic> toJson() => {'id':id,'nombre':nombre,'dosis':dosis,'hora':hora,'codigo':codigo,'tomado':tomado}; factory Medicamento.fromJson(Map<String,dynamic> j) => Medicamento(id: (j['id']??'').toString(), nombre: j['nombre']??'', dosis: j['dosis']??'', hora: j['hora']??'', codigo: j['codigo']??'', tomado: j['tomado']??false); }
class Movimiento implements _UvidaRecord { @override String id; String concepto; double monto; bool esIngreso; String fecha; Movimiento({ String? id, required this.concepto, required this.monto, required this.esIngreso, required this.fecha, }) : id = id ?? _newRecordId(); @override Map<String,dynamic> toJson() => {'id':id,'concepto':concepto,'monto':monto,'esIngreso':esIngreso,'fecha':fecha}; factory Movimiento.fromJson(Map<String,dynamic> j) => Movimiento(id: (j['id']??'').toString(), concepto: j['concepto']??'', monto: (j['monto'] as num? ?? 0).toDouble(), esIngreso: j['esIngreso']??true, fecha: j['fecha']??''); }
class Compra implements _UvidaRecord { @override String id; String nombre; String codigo; bool comprado; Compra({ String? id, required this.nombre, this.codigo = '', this.comprado = false, }) : id = id ?? _newRecordId(); @override Map<String,dynamic> toJson() => {'id':id,'nombre':nombre,'codigo':codigo,'comprado':comprado}; factory Compra.fromJson(Map<String,dynamic> j) => Compra(id: (j['id']??'').toString(), nombre: j['nombre']??'', codigo: j['codigo']??'', comprado: j['comprado']??false); }
class Cita implements _UvidaRecord { @override String id; String titulo; String fecha; String lugar; String tipoLugar; String doctor; String motivo; String fechaISO; String hora; Cita({ String? id, required this.titulo, required this.fecha, required this.lugar, required this.tipoLugar, this.doctor = '', this.motivo = '', this.fechaISO = '', this.hora = '', }) : id = id ?? _newRecordId(); @override Map<String,dynamic> toJson() => {'id':id,'titulo':titulo,'fecha':fecha,'lugar':lugar,'tipoLugar':tipoLugar,'doctor':doctor,'motivo':motivo,'fechaISO':fechaISO,'hora':hora}; factory Cita.fromJson(Map<String,dynamic> j) { String tit = j['titulo']??''; String doc = j['doctor']??''; if (doc.isEmpty && tit.isNotEmpty) { doc = tit; } return Cita(id: (j['id']??'').toString(), titulo: tit, fecha: j['fecha']??'', lugar: j['lugar']??'', tipoLugar: j['tipoLugar']??'EBAIS', doctor: doc, motivo: j['motivo']??'', fechaISO: j['fechaISO']??'', hora: j['hora']??''); } String get tituloMostrar { if (doctor.isNotEmpty && motivo.isNotEmpty) return 'Dr(a). $doctor - $motivo'; if (doctor.isNotEmpty) return doctor; return titulo; } String get fechaMostrar { if (fechaISO.isNotEmpty) { try { final d = DateTime.parse(fechaISO); return '${d.day}/${d.month}/${d.year}${hora.isNotEmpty ? ' - $hora' : ''}'; } catch (_) {} } return fecha; } }
String _dosDigitos(int n) { return n < 10 ? '0$n' : '$n'; }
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
    final localFotoPath = localFoto ?? (canUseLegacy ? prefs.getString('foto_perfil') : null);
    if (uid != null) {
      await prefs.setString(_profileKey(uid, 'nombre'), localNombre);
      await prefs.setString(_profileKey(uid, 'emergencia'), localEmergencia);
      await prefs.setString(_profileKey(uid, 'correo'), localCorreo);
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
      await prefs.remove(photoKey);
      if (uid != null && prefs.getString('_uvida_legacy_owner_uid') == uid) await prefs.remove('foto_perfil');
      if (mounted) setState(() => fotoPath = null);
      return;
    }
    if (opcion == 'camara' || opcion == 'galeria') {
      final picker = ImagePicker();
      final XFile? img = await picker.pickImage(source: opcion == 'camara' ? ImageSource.camera : ImageSource.gallery, imageQuality: 70);
      if (img != null) {
        await prefs.setString(photoKey, img.path);
        if (mounted) setState(() => fotoPath = img.path);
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

  void _irA(int i) => setState(() => _index = i);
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
      ComprasPage(compras: compras, onAdd: (record) => _agregarRegistro('compras', compras, record), onToggle: (i) { if (i >= 0 && i < compras.length) { _cambiar(() => compras[i].comprado = !compras[i].comprado); _guardarRegistro('compras', compras[i]); } }, onDelete: (i) => _eliminarRegistro('compras', compras, i), onEdit: (i, record) => _editarRegistro('compras', compras, i, record)),
      CitasPage(citas: citas, onAdd: (record) => _agregarRegistro('citas', citas, record), onDelete: (i) => _eliminarRegistro('citas', citas, i), onEdit: (i, record) => _editarRegistro('citas', citas, i, record)),
      PerfilPage(nombre: widget.nombre, emergencia: widget.emergencia, correo: widget.correo, onCambiarCorreo: widget.onCambiarCorreo, fotoPath: widget.fotoPath, onEditarNombre: widget.onEditarNombre, onCambiarEmergencia: widget.onCambiarEmergencia, onCambiarFoto: widget.onCambiarFoto),
    ];
    return Scaffold(body: pages[_index], bottomNavigationBar: NavigationBar(selectedIndex: _index, onDestinationSelected: (i) => setState(() => _index = i), indicatorColor: uvidaGreen.withOpacity(0.15), destinations: const [NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'), NavigationDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: 'Salud'), NavigationDestination(icon: Icon(Icons.medication_outlined), selectedIcon: Icon(Icons.medication), label: 'Medicamentos'), NavigationDestination(icon: Icon(Icons.attach_money), selectedIcon: Icon(Icons.attach_money), label: 'Dinero'), NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: 'Compras'), NavigationDestination(icon: Icon(Icons.calendar_today_outlined), selectedIcon: Icon(Icons.calendar_today), label: 'Citas'), NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil')]),);
  }
}
// ================= INICIO =================
class HomePage extends StatelessWidget {
  final String nombre; final String emergencia; final String correo; final String? fotoPath; final VoidCallback onEditarNombre; final VoidCallback onCambiarFoto; final VoidCallback onCambiarCorreo; final List<bool> insulinaHoy; final Function(int) onToggleInsulina; final List<Glicemia> glicemias; final double saldo; final VoidCallback onGoSalud; final VoidCallback onGoMedicamentos; final VoidCallback onGoDinero; final VoidCallback onGoCompras; final VoidCallback onGoCitas; final ScrollController scrollController;
  const HomePage({super.key, required this.nombre, required this.emergencia, required this.correo, required this.fotoPath, required this.onEditarNombre, required this.onCambiarFoto, required this.onCambiarCorreo, required this.insulinaHoy, required this.onToggleInsulina, required this.glicemias, required this.saldo, required this.onGoSalud, required this.onGoMedicamentos, required this.onGoDinero, required this.onGoCompras, required this.onGoCitas, required this.scrollController,});
  Widget _avatar() { if (fotoPath != null) { return ClipRRect(borderRadius: BorderRadius.circular(26), child: Image.file(File(fotoPath!), width: 52, height: 52, fit: BoxFit.cover,),); } return Container(width: 52, height: 52, decoration: BoxDecoration(color: temaUvida(temaUvidaNotifier.value).cardColor, borderRadius: BorderRadius.circular(26),), child: ClipRRect(borderRadius: BorderRadius.circular(26), child: Image.asset('assets/logo.png', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.favorite, color: uvidaGreen),),),); }
  @override Widget build(BuildContext context) { int puestas = insulinaHoy.where((e) => e).length; final List<String> horas = ['7:00 AM - Transparente','7:00 AM - Lechosa','1:00 PM - Transparente','7:00 PM - Transparente','7:00 PM - Lechosa',]; return SingleChildScrollView(controller: scrollController, child: Column(children: [ GestureDetector(onTap: onEditarNombre, child: Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(20, 50, 20, 24), decoration: const BoxDecoration(gradient: LinearGradient(colors: [uvidaGreen, uvidaBlue], begin: Alignment.topLeft, end: Alignment.bottomRight,), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28),),), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ Row(children: [_avatar(), const SizedBox(width: 12), const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('UVIDA', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900,),), Text('Unidad de Vida y Salud', style: TextStyle(color: Colors.white70, fontSize: 12,),),],), const Spacer(), IconButton(onPressed: onEditarNombre, icon: const Icon(Icons.edit, color: Colors.white),),],), const SizedBox(height: 22), Row(children: [Expanded(child: Text('Hola, $nombre', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold,),),), const Icon(Icons.edit, color: Colors.white70, size: 20),],), const Text('Toca aquí para editar tu nombre', style: TextStyle(color: Colors.white70, fontSize: 12),), ],),),), Padding(padding: const EdgeInsets.all(16), child: Column(children: [ Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: temaUvida(temaUvidaNotifier.value).cardColor, borderRadius: BorderRadius.circular(16),), child: Row(children: [Text('₡${saldo.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold,),), const SizedBox(width: 8), const Text('Saldo actual', style: TextStyle(color: Colors.grey),), const Spacer(), ElevatedButton(onPressed: onGoDinero, style: ElevatedButton.styleFrom(backgroundColor: uvidaGreen, foregroundColor: Colors.white,), child: const Text('Ver Dinero'),),],),), const SizedBox(height: 12), _MenuCard(icon: Icons.bloodtype, color: Colors.blue, titulo: 'Insulina de Hoy', subtitulo: '$puestas de 5 puestas - Toca para ver abajo', onTap: () { scrollController.animateTo(scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 500), curve: Curves.easeOut,); },), _MenuCard(icon: Icons.medication, color: Colors.green, titulo: 'Medicamentos', subtitulo: 'Toca para abrir', onTap: onGoMedicamentos,), _MenuCard(icon: Icons.favorite, color: Colors.red, titulo: 'Mi Salud - Glicemia y Presión', subtitulo: glicemias.isEmpty ? 'Sin registros - Toca para agregar' : 'Glicemia: ${glicemias.first.valor} mg/dL', onTap: onGoSalud,), _MenuCard(icon: Icons.attach_money, color: Colors.green, titulo: 'Dinero', subtitulo: 'Toca para abrir', onTap: onGoDinero,), _MenuCard(icon: Icons.shopping_cart, color: Colors.orange, titulo: 'Compras', subtitulo: 'Toca para abrir', onTap: onGoCompras,), _MenuCard(icon: Icons.calendar_today, color: Colors.purple, titulo: 'Citas', subtitulo: 'Toca para abrir', onTap: onGoCitas,), const SizedBox(height: 12), Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.withOpacity(0.3)),), child: Column(children: [const Text('¿Emergencia?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red,),), Text('Llamar a Emergencias $emergencia', style: const TextStyle(color: Colors.grey),), const SizedBox(height: 10), ElevatedButton.icon(onPressed: () => launchUrl(Uri.parse('tel:$emergencia')), icon: const Icon(Icons.emergency), label: Text('LLAMAR $emergencia'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48),),),],),), const SizedBox(height: 16), const Text('Insulina de hoy - toque para marcar', style: TextStyle(fontWeight: FontWeight.bold),), const SizedBox(height: 8), ...List.generate(5, (i) => Card(child: CheckboxListTile(title: Text(horas[i]), value: insulinaHoy[i], onChanged: (_) => onToggleInsulina(i),),),), ],),), ],),); }
}
class _MenuCard extends StatelessWidget { final IconData icon; final Color color; final String titulo; final String subtitulo; final VoidCallback onTap; const _MenuCard({required this.icon, required this.color, required this.titulo, required this.subtitulo, required this.onTap,}); @override Widget build(BuildContext context) { return Card(color: temaUvida(temaUvidaNotifier.value).cardColor, margin: const EdgeInsets.only(bottom: 8), child: ListTile(leading: CircleAvatar(backgroundColor: color.withOpacity(0.15), child: Icon(icon, color: color),), title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold),), subtitle: Text(subtitulo), trailing: const Icon(Icons.arrow_forward_ios, size: 14), onTap: onTap,),); } }

// ================= SALUD =================
class SaludPage extends StatefulWidget { final List<Glicemia> glicemias; final List<Presion> presiones; final Function(Glicemia) onAddGlicemia; final Function(Presion) onAddPresion; final Function(int) onDeleteGlicemia; final Function(int) onDeletePresion; final Function(int, Glicemia) onEditGlicemia; final Function(int, Presion) onEditPresion; const SaludPage({super.key, required this.glicemias, required this.presiones, required this.onAddGlicemia, required this.onAddPresion, required this.onDeleteGlicemia, required this.onDeletePresion, required this.onEditGlicemia, required this.onEditPresion,}); @override State<SaludPage> createState() => _SaludPageState(); }
class _SaludPageState extends State<SaludPage> with SingleTickerProviderStateMixin {
  late TabController _tab; @override void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); } @override void dispose() { _tab.dispose(); super.dispose(); }
  String estadoGlicemia(int v) { if (v < 70) return 'BAJA'; if (v <= 140) return 'NORMAL'; if (v <= 180) return 'ALTA'; return 'MUY ALTA'; } Color colorGlicemia(int v) { if (v < 70) return Colors.blue; if (v <= 140) return Colors.green; if (v <= 180) return Colors.orange; return Colors.red; } String estadoPresion(int a, int b) { if (a < 120 && b < 80) return 'NORMAL'; if (a < 130 && b < 85) return 'NORMAL ALTA'; if (a < 140 && b < 90) return 'ALTA'; return 'MUY ALTA'; } Color colorPresion(int a, int b) { if (a < 120 && b < 80) return Colors.green; if (a < 130 && b < 85) return Colors.teal; if (a < 140 && b < 90) return Colors.orange; return Colors.red; }
  void _addGlicemia() { final valorC = TextEditingController(); String momento = 'Antes de comer'; showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Nueva Glicemia'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: valorC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Valor mg/dL Ej: 110', border: OutlineInputBorder(),),), const SizedBox(height: 12), DropdownButtonFormField<String>(value: momento, items: const [DropdownMenuItem(value: 'Antes de comer', child: Text('Antes de comer'),), DropdownMenuItem(value: 'Después de comer', child: Text('Después de comer'),), DropdownMenuItem(value: 'En ayunas', child: Text('En ayunas'),), DropdownMenuItem(value: 'Antes de dormir', child: Text('Antes de dormir'),),], onChanged: (v) => momento = v ?? momento, decoration: const InputDecoration(border: OutlineInputBorder()),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (valorC.text.isNotEmpty) { widget.onAddGlicemia(Glicemia(fecha: '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', hora: TimeOfDay.now().format(context), valor: int.tryParse(valorC.text) ?? 0, momento: momento,)); Navigator.pop(context); } }, child: const Text('Guardar'),),],),); }
  void _editGlicemia(int i) { final g = widget.glicemias[i]; final valorC = TextEditingController(text: '${g.valor}'); String momento = g.momento; showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Editar Glicemia'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: valorC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Valor mg/dL', border: OutlineInputBorder(),),), const SizedBox(height: 12), DropdownButtonFormField<String>(value: momento, items: const [DropdownMenuItem(value: 'Antes de comer', child: Text('Antes de comer'),), DropdownMenuItem(value: 'Después de comer', child: Text('Después de comer'),), DropdownMenuItem(value: 'En ayunas', child: Text('En ayunas'),), DropdownMenuItem(value: 'Antes de dormir', child: Text('Antes de dormir'),),], onChanged: (v) => momento = v ?? momento, decoration: const InputDecoration(border: OutlineInputBorder()),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (valorC.text.isNotEmpty) { widget.onEditGlicemia(i, Glicemia(fecha: g.fecha, hora: g.hora, valor: int.tryParse(valorC.text) ?? g.valor, momento: momento)); Navigator.pop(context); } }, child: const Text('Guardar cambios'),),],),); }
  void _addPresion() { final altaC = TextEditingController(); final bajaC = TextEditingController(); final pulsoC = TextEditingController(); showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Nueva Presión Arterial'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: altaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Alta (Ej: 120)', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: bajaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Baja (Ej: 80)', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: pulsoC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pulso (Ej: 72)', border: OutlineInputBorder(),),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (altaC.text.isNotEmpty && bajaC.text.isNotEmpty) { widget.onAddPresion(Presion(fecha: '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', hora: TimeOfDay.now().format(context), alta: int.tryParse(altaC.text) ?? 0, baja: int.tryParse(bajaC.text) ?? 0, pulso: int.tryParse(pulsoC.text) ?? 0,)); Navigator.pop(context); } }, child: const Text('Guardar'),),],),); }
  void _editPresion(int i) { final p = widget.presiones[i]; final altaC = TextEditingController(text: '${p.alta}'); final bajaC = TextEditingController(text: '${p.baja}'); final pulsoC = TextEditingController(text: '${p.pulso}'); showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Editar Presión'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: altaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Alta', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: bajaC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Baja', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: pulsoC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pulso', border: OutlineInputBorder(),),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { widget.onEditPresion(i, Presion(fecha: p.fecha, hora: p.hora, alta: int.tryParse(altaC.text) ?? p.alta, baja: int.tryParse(bajaC.text) ?? p.baja, pulso: int.tryParse(pulsoC.text) ?? p.pulso)); Navigator.pop(context); }, child: const Text('Guardar cambios'),),],),); }
  @override Widget build(BuildContext context) { return Scaffold(appBar: AppBar(title: const Text('Mi Salud'), bottom: TabBar(controller: _tab, labelColor: uvidaGreen, tabs: const [Tab(icon: Icon(Icons.bloodtype), text: 'Glicemia'), Tab(icon: Icon(Icons.monitor_heart), text: 'Presión'),],),), body: TabBarView(controller: _tab, children: [ Column(children: [ Container(margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: temaUvida(temaUvidaNotifier.value).cardColor, borderRadius: BorderRadius.circular(16),), child: Row(children: [const Icon(Icons.bloodtype, color: Colors.orange, size: 40), const SizedBox(width: 12), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Última Glicemia', style: TextStyle(color: Colors.grey),), Text(widget.glicemias.isEmpty ? '--' : '${widget.glicemias.first.valor} mg/dL', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold,),),],), const Spacer(), ElevatedButton.icon(onPressed: _addGlicemia, icon: const Icon(Icons.add), label: const Text('Agregar'), style: ElevatedButton.styleFrom(backgroundColor: uvidaGreen, foregroundColor: Colors.white,),),],),), Expanded(child: widget.glicemias.isEmpty ? const Center(child: Text('No hay registros todavía.')) : ListView.builder(itemCount: widget.glicemias.length, itemBuilder: (c, i) { final g = widget.glicemias[i]; final col = colorGlicemia(g.valor); return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6,), child: ListTile(leading: CircleAvatar(backgroundColor: col.withOpacity(0.15), child: Icon(Icons.bloodtype, color: col),), title: Text('${g.valor} mg/dL - ${estadoGlicemia(g.valor)}', style: TextStyle(fontWeight: FontWeight.bold, color: col,),), subtitle: Text('${g.fecha}  ${g.hora}  •  ${g.momento}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editGlicemia(i),), IconButton(icon: const Icon(Icons.delete_outline, color: Colors.grey,), onPressed: () => widget.onDeleteGlicemia(i),),],),),); },),), ],), Column(children: [ Container(margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: temaUvida(temaUvidaNotifier.value).cardColor, borderRadius: BorderRadius.circular(16),), child: Row(children: [const Icon(Icons.monitor_heart, color: Colors.red, size: 40), const SizedBox(width: 12), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Última Presión', style: TextStyle(color: Colors.grey),), Text(widget.presiones.isEmpty ? '--' : '${widget.presiones.first.alta}/${widget.presiones.first.baja}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold,),),],), const Spacer(), ElevatedButton.icon(onPressed: _addPresion, icon: const Icon(Icons.add), label: const Text('Agregar'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white,),),],),), Expanded(child: widget.presiones.isEmpty ? const Center(child: Text('No hay registros todavía.')) : ListView.builder(itemCount: widget.presiones.length, itemBuilder: (c, i) { final p = widget.presiones[i]; final col = colorPresion(p.alta, p.baja); return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6,), child: ListTile(leading: CircleAvatar(backgroundColor: col.withOpacity(0.15), child: Icon(Icons.monitor_heart, color: col),), title: Text('${p.alta}/${p.baja}  •  Pulso ${p.pulso}  - ${estadoPresion(p.alta, p.baja)}', style: TextStyle(fontWeight: FontWeight.bold, color: col,),), subtitle: Text('${p.fecha}  ${p.hora}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editPresion(i),), IconButton(icon: const Icon(Icons.delete_outline, color: Colors.grey,), onPressed: () => widget.onDeletePresion(i),),],),),); },),), ],), ],),); }
}

// ================= MEDICAMENTOS =================
class MedicamentosPage extends StatelessWidget { final List<Medicamento> medicamentos; final Function(Medicamento) onAdd; final Function(int) onToggle; final Function(int) onDelete; final Function(int, Medicamento) onEdit; const MedicamentosPage({super.key, required this.medicamentos, required this.onAdd, required this.onToggle, required this.onDelete, required this.onEdit,});
  Future<void> _escanear(BuildContext context) async { final codigo = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScanPage(titulo: 'Escanear Medicamento'),),); if (codigo == null || codigo.isEmpty) return; if (!context.mounted) return; final n = TextEditingController(text: 'Medicamento $codigo'); final d = TextEditingController(); final h = TextEditingController(); showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Medicamento Escaneado'), content: Column(mainAxisSize: MainAxisSize.min, children: [Text('Código: $codigo', style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 12), TextField(controller: n, decoration: const InputDecoration(labelText: 'Nombre del medicamento', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: d, decoration: const InputDecoration(labelText: 'Dosis Ej: 500mg', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: h, decoration: const InputDecoration(labelText: 'Hora Ej: 7:00 AM', border: OutlineInputBorder(),),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (n.text.isNotEmpty) { onAdd(Medicamento(nombre: n.text, dosis: d.text, hora: h.text, codigo: codigo,)); Navigator.pop(context); } }, child: const Text('Guardar'),),],),); }
  void _agregarManual(BuildContext context) { final n = TextEditingController(); final d = TextEditingController(); final h = TextEditingController(); showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Nuevo Medicamento'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: n, decoration: const InputDecoration(labelText: 'Nombre Ej: Metformina', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: d, decoration: const InputDecoration(labelText: 'Dosis Ej: 500mg', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: h, decoration: const InputDecoration(labelText: 'Hora Ej: 7:00 AM', border: OutlineInputBorder(),),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (n.text.isNotEmpty) { onAdd(Medicamento(nombre: n.text, dosis: d.text, hora: h.text)); Navigator.pop(context); } }, child: const Text('Guardar'),),],),); }
  void _editar(BuildContext context, int i) { final m = medicamentos[i]; final n = TextEditingController(text: m.nombre); final d = TextEditingController(text: m.dosis); final h = TextEditingController(text: m.hora); showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Editar Medicamento'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: n, decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: d, decoration: const InputDecoration(labelText: 'Dosis', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: h, decoration: const InputDecoration(labelText: 'Hora', border: OutlineInputBorder(),),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (n.text.isNotEmpty) { onEdit(i, Medicamento(nombre: n.text, dosis: d.text, hora: h.text, codigo: m.codigo, tomado: m.tomado)); Navigator.pop(context); } }, child: const Text('Guardar cambios'),),],),); }
  @override Widget build(BuildContext context) { return Scaffold(appBar: AppBar(title: const Text('Medicamentos'), actions: [IconButton(icon: const Icon(Icons.qr_code_scanner), tooltip: 'Escanear medicamento', onPressed: () => _escanear(context),),],), floatingActionButton: Column(mainAxisSize: MainAxisSize.min, children: [FloatingActionButton(heroTag: 'scan_med', onPressed: () => _escanear(context), backgroundColor: Colors.blue, foregroundColor: Colors.white, tooltip: 'Escanear producto', child: const Icon(Icons.qr_code_scanner),), const SizedBox(height: 10), FloatingActionButton(heroTag: 'add_med', onPressed: () => _agregarManual(context), backgroundColor: uvidaGreen, foregroundColor: Colors.white, child: const Icon(Icons.add),),],), body: medicamentos.isEmpty ? const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Sin medicamentos.\nToque + para agregar o el botón azul para ESCANEAR.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16),),),) : ListView.builder(itemCount: medicamentos.length, itemBuilder: (c, i) { final m = medicamentos[i]; return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6,), child: ListTile(leading: Checkbox(value: m.tomado, onChanged: (_) => onToggle(i),), title: Text(m.nombre, style: TextStyle(fontWeight: FontWeight.bold, decoration: m.tomado ? TextDecoration.lineThrough : null,),), subtitle: Text('${m.dosis} • ${m.hora} • ${m.tomado ? "Tomado ✓" : "Pendiente"}${m.codigo.isNotEmpty ? "\nCódigo: ${m.codigo}" : ""}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editar(context, i),), IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => onDelete(i),),],),),); },),); }
}

// ================= DINERO =================
class DineroPage extends StatelessWidget { final List<Movimiento> movimientos; final double saldo; final Function(Movimiento) onAdd; final Function(int) onDelete; final Function(int, Movimiento) onEdit; const DineroPage({super.key, required this.movimientos, required this.saldo, required this.onAdd, required this.onDelete, required this.onEdit,});
  void _editar(BuildContext context, int i) { final mv = movimientos[i]; final c = TextEditingController(text: mv.concepto); final m = TextEditingController(text: mv.monto.toStringAsFixed(0)); bool ingreso = mv.esIngreso; showDialog(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(title: const Text('Editar Movimiento'), content: Column(mainAxisSize: MainAxisSize.min, children: [Row(children: [Expanded(child: ChoiceChip(label: const Text('Ingreso'), selected: ingreso, onSelected: (_) => setS(() => ingreso = true),),), const SizedBox(width: 8), Expanded(child: ChoiceChip(label: const Text('Gasto'), selected: !ingreso, onSelected: (_) => setS(() => ingreso = false),),),],), const SizedBox(height: 12), TextField(controller: c, decoration: const InputDecoration(labelText: 'Concepto', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: m, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monto ₡', border: OutlineInputBorder(),),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (c.text.isNotEmpty && m.text.isNotEmpty) { onEdit(i, Movimiento(concepto: c.text, monto: double.tryParse(m.text) ?? mv.monto, esIngreso: ingreso, fecha: mv.fecha)); Navigator.pop(context); } }, child: const Text('Guardar cambios'),),],),),); }
  @override Widget build(BuildContext context) { return Scaffold(appBar: AppBar(title: const Text('Dinero')), floatingActionButton: FloatingActionButton(onPressed: () { final c = TextEditingController(); final m = TextEditingController(); bool ingreso = true; showDialog(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(title: const Text('Nuevo Movimiento'), content: Column(mainAxisSize: MainAxisSize.min, children: [Row(children: [Expanded(child: ChoiceChip(label: const Text('Ingreso'), selected: ingreso, onSelected: (_) => setS(() => ingreso = true),),), const SizedBox(width: 8), Expanded(child: ChoiceChip(label: const Text('Gasto'), selected: !ingreso, onSelected: (_) => setS(() => ingreso = false),),),],), const SizedBox(height: 12), TextField(controller: c, decoration: const InputDecoration(labelText: 'Concepto Ej: Pensión', border: OutlineInputBorder(),),), const SizedBox(height: 10), TextField(controller: m, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monto ₡ Ej: 50000', border: OutlineInputBorder(),),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (c.text.isNotEmpty && m.text.isNotEmpty) { onAdd(Movimiento(concepto: c.text, monto: double.tryParse(m.text) ?? 0, esIngreso: ingreso, fecha: '${DateTime.now().day}/${DateTime.now().month}',)); Navigator.pop(context); } }, child: const Text('Guardar'),),],),),); }, backgroundColor: uvidaGreen, foregroundColor: Colors.white, child: const Icon(Icons.add),), body: Column(children: [Container(margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(20), width: double.infinity, decoration: BoxDecoration(color: uvidaGreen, borderRadius: BorderRadius.circular(16),), child: Column(children: [const Text('Saldo Actual', style: TextStyle(color: Colors.white70),), Text('₡${saldo.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold,),),],),), Expanded(child: movimientos.isEmpty ? const Center(child: Text('Sin movimientos.\nToque + para agregar ingreso o gasto.', textAlign: TextAlign.center,),) : ListView.builder(itemCount: movimientos.length, itemBuilder: (c, i) { final mv = movimientos[i]; return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4,), child: ListTile(leading: CircleAvatar(backgroundColor: mv.esIngreso ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15), child: Icon(mv.esIngreso ? Icons.arrow_upward : Icons.arrow_downward, color: mv.esIngreso ? Colors.green : Colors.red,),), title: Text(mv.concepto, style: const TextStyle(fontWeight: FontWeight.bold),), subtitle: Text(mv.fecha), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('${mv.esIngreso ? "+" : "-"}₡${mv.monto.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, color: mv.esIngreso ? Colors.green : Colors.red,),), IconButton(icon: const Icon(Icons.edit, color: Colors.blue, size: 20), onPressed: () => _editar(context, i),), IconButton(icon: const Icon(Icons.delete_outline, size: 20,), onPressed: () => onDelete(i),),],),),); },),),],),); }
}

// ================= COMPRAS =================
class ComprasPage extends StatelessWidget { final List<Compra> compras; final Function(Compra) onAdd; final Function(int) onToggle; final Function(int) onDelete; final Function(int, Compra) onEdit; const ComprasPage({super.key, required this.compras, required this.onAdd, required this.onToggle, required this.onDelete, required this.onEdit,});
  Future<void> _escanear(BuildContext context) async { final codigo = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScanPage(titulo: 'Escanear Producto'),),); if (codigo == null || codigo.isEmpty) return; if (!context.mounted) return; final c = TextEditingController(text: 'Producto $codigo'); showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Producto Escaneado'), content: Column(mainAxisSize: MainAxisSize.min, children: [Text('Código: $codigo', style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 12), TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Nombre del producto', border: OutlineInputBorder(),),),],), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (c.text.isNotEmpty) { onAdd(Compra(nombre: c.text, codigo: codigo)); Navigator.pop(context); } }, child: const Text('Agregar'),),],),); }
  void _agregarManual(BuildContext context) { final c = TextEditingController(); showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Agregar a la lista'), content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Ej: Leche, Pan, Huevos', border: OutlineInputBorder(),),), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (c.text.isNotEmpty) { onAdd(Compra(nombre: c.text)); Navigator.pop(context); } }, child: const Text('Agregar'),),],),); }
  void _editar(BuildContext context, int i) { final cp = compras[i]; final c = TextEditingController(text: cp.nombre); showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Editar Producto'), content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Nombre del producto', border: OutlineInputBorder(),),), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'),), ElevatedButton(onPressed: () { if (c.text.isNotEmpty) { onEdit(i, Compra(nombre: c.text, codigo: cp.codigo, comprado: cp.comprado)); Navigator.pop(context); } }, child: const Text('Guardar cambios'),),],),); }
  @override Widget build(BuildContext context) { return Scaffold(appBar: AppBar(title: const Text('Compras'), actions: [IconButton(icon: const Icon(Icons.qr_code_scanner), tooltip: 'Escanear producto', onPressed: () => _escanear(context),),],), floatingActionButton: Column(mainAxisSize: MainAxisSize.min, children: [FloatingActionButton(heroTag: 'scan_compra', onPressed: () => _escanear(context), backgroundColor: Colors.blue, foregroundColor: Colors.white, tooltip: 'Escanear producto', child: const Icon(Icons.qr_code_scanner),), const SizedBox(height: 10), FloatingActionButton(heroTag: 'add_compra', onPressed: () => _agregarManual(context), backgroundColor: Colors.orange, foregroundColor: Colors.white, child: const Icon(Icons.add),),],), body: compras.isEmpty ? const Center(child: Text('Lista vacía.\nToque + para agregar o el botón azul para ESCANEAR.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16),),) : ListView.builder(itemCount: compras.length, itemBuilder: (c, i) { final cp = compras[i]; return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4,), child: CheckboxListTile(value: cp.comprado, onChanged: (_) => onToggle(i), title: Text(cp.nombre, style: TextStyle(decoration: cp.comprado ? TextDecoration.lineThrough : null,),), subtitle: cp.codigo.isNotEmpty ? Text('Código: ${cp.codigo}') : null, secondary: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editar(context, i),), IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => onDelete(i),),],),),); },),); }
}

// ================= CITAS 2.0 - CORREGIDO =================
class CitasPage extends StatelessWidget { final List<Cita> citas; final Function(Cita) onAdd; final Function(int) onDelete; final Function(int, Cita) onEdit; const CitasPage({super.key, required this.citas, required this.onAdd, required this.onDelete, required this.onEdit,});
  Future<Cita?> _mostrarFormulario(BuildContext context, {Cita? existente}) async {
    final doctorC = TextEditingController(text: existente?.doctor ?? existente?.titulo ?? '');
    final motivoC = TextEditingController(text: existente?.motivo ?? '');
    final lugarC = TextEditingController(text: existente?.lugar ?? '');
    String tipoLugar = existente?.tipoLugar ?? 'EBAIS';
    DateTime? fechaSel; TimeOfDay? horaSel;
    if (existente != null && existente.fechaISO.isNotEmpty) { try { fechaSel = DateTime.parse(existente.fechaISO); } catch (_) {} }
    if (existente != null && existente.hora.isNotEmpty) { final p = existente.hora.split(':'); if (p.length >= 2) horaSel = TimeOfDay(hour: int.tryParse(p[0]) ?? 9, minute: int.tryParse(p[1]) ?? 0); }
    return showDialog<Cita>(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setS) {
      final DateTime? f = fechaSel;
      final TimeOfDay? h = horaSel;
      String textoFecha = 'Elegir fecha';
      if (f != null) { textoFecha = 'Fecha: ${f.day}/${f.month}/${f.year}'; }
      String textoHora = 'Elegir hora';
      if (h != null) { textoHora = 'Hora: ${h.format(ctx)}'; }
      return AlertDialog(title: Text(existente == null ? 'Nueva Cita' : 'Editar Cita'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: doctorC, decoration: const InputDecoration(labelText: 'Nombre del doctor Ej: Ligia Sancho Brenes', border: OutlineInputBorder(),),),
      const SizedBox(height: 10),
      TextField(controller: motivoC, decoration: const InputDecoration(labelText: 'Motivo Ej: Control diabetes', border: OutlineInputBorder(),),),
      const SizedBox(height: 12),
      const Align(alignment: Alignment.centerLeft, child: Text('¿Dónde es la cita?', style: TextStyle(fontWeight: FontWeight.bold),),),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(value: tipoLugar, items: const [DropdownMenuItem(value: 'EBAIS', child: Text('EBAIS'),), DropdownMenuItem(value: 'CLINICA', child: Text('CLINICA'),), DropdownMenuItem(value: 'HOSPITAL', child: Text('HOSPITAL'),),], onChanged: (v) { if (v != null) setS(() => tipoLugar = v); }, decoration: const InputDecoration(border: OutlineInputBorder(),),),
      const SizedBox(height: 10),
      TextField(controller: lugarC, decoration: const InputDecoration(labelText: 'Nombre del lugar Ej: Hospital San Carlos', border: OutlineInputBorder(),),),
      const SizedBox(height: 12),
      ListTile(leading: const Icon(Icons.calendar_today), title: Text(textoFecha), trailing: const Icon(Icons.arrow_forward_ios, size: 14), onTap: () async { final d = await showDatePicker(context: ctx, initialDate: f ?? DateTime.now(), firstDate: DateTime(2024), lastDate: DateTime(2030), locale: const Locale('es')); if (d != null) setS(() => fechaSel = d); },),
      ListTile(leading: const Icon(Icons.access_time), title: Text(textoHora), trailing: const Icon(Icons.arrow_forward_ios, size: 14), onTap: () async { final t = await showTimePicker(context: ctx, initialTime: h ?? const TimeOfDay(hour: 9, minute: 0)); if (t != null) setS(() => horaSel = t); },),
      const SizedBox(height: 8),
      const Text('Al guardar, toque el icono naranja de calendario para pasarla a su Google Calendar ya con fecha y hora correctas.', style: TextStyle(fontSize: 12, color: Colors.grey)),
    ],),), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar'),), ElevatedButton(onPressed: () {
      if (doctorC.text.trim().isEmpty) return;
      final DateTime? f2 = fechaSel;
      final TimeOfDay? h2 = horaSel;
      String fechaTxt = '';
      String fechaISO = '';
      String horaTxt = '';
      if (f2 != null) { fechaISO = f2.toIso8601String(); fechaTxt = '${f2.day}/${f2.month}/${f2.year}'; }
      if (h2 != null) { horaTxt = '${_dosDigitos(h2.hour)}:${_dosDigitos(h2.minute)}'; if (fechaTxt.isNotEmpty) fechaTxt += ' - $horaTxt'; }
      Navigator.pop(ctx, Cita(titulo: doctorC.text.trim(), fecha: fechaTxt.isNotEmpty ? fechaTxt : (existente?.fecha ?? ''), lugar: lugarC.text.trim(), tipoLugar: tipoLugar, doctor: doctorC.text.trim(), motivo: motivoC.text.trim(), fechaISO: fechaISO, hora: horaTxt));
    }, child: Text(existente == null ? 'Guardar' : 'Guardar cambios'),),],);
    },),);
  }
  @override Widget build(BuildContext context) { return Scaffold(appBar: AppBar(title: const Text('Citas'), actions: [IconButton(icon: const Icon(Icons.calendar_month), tooltip: 'Abrir Calendario de Google', onPressed: () => launchUrl(Uri.parse('https://calendar.google.com/'), mode: LaunchMode.externalApplication))]), floatingActionButton: FloatingActionButton(onPressed: () async { final nueva = await _mostrarFormulario(context); if (nueva != null) onAdd(nueva); }, backgroundColor: Colors.purple, foregroundColor: Colors.white, child: const Icon(Icons.add),), body: citas.isEmpty ? const Center(child: Text('Sin citas agendadas.\nToque + para agregar.\nLas citas de EDUS se copian aquí a mano, porque EDUS no permite conexión automática.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16),),) : ListView.builder(itemCount: citas.length, itemBuilder: (c, i) { final ct = citas[i]; return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6,), child: ListTile(leading: const CircleAvatar(backgroundColor: Colors.purpleAccent, child: Icon(Icons.calendar_today, color: Colors.white),), title: Text(ct.tituloMostrar, style: const TextStyle(fontWeight: FontWeight.bold),), subtitle: Text('${ct.tipoLugar} • ${ct.fechaMostrar}\nLugar: ${ct.lugar}${ct.motivo.isNotEmpty ? '\nMotivo: ${ct.motivo}' : ''}'), isThreeLine: true, trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: const Icon(Icons.calendar_month, color: Colors.orange), tooltip: 'Pasar a mi Calendario', onPressed: () => abrirCitaEnCalendario(ct),), IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () async { final editada = await _mostrarFormulario(context, existente: ct); if (editada != null) onEdit(i, editada); },), IconButton(icon: const Icon(Icons.phone, color: Colors.green), onPressed: () => launchUrl(Uri.parse('tel:911')),), IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => onDelete(i),),],),),); },),); }
}

// ================= PERFIL =================
class PerfilPage extends StatelessWidget { final String nombre; final String emergencia; final String correo; final String? fotoPath; final VoidCallback onEditarNombre; final VoidCallback onCambiarEmergencia; final VoidCallback onCambiarFoto; final VoidCallback onCambiarCorreo; const PerfilPage({super.key, required this.nombre, required this.emergencia, required this.correo, required this.fotoPath, required this.onEditarNombre, required this.onCambiarEmergencia, required this.onCambiarFoto, required this.onCambiarCorreo,}); @override Widget build(BuildContext context) { final bool esClaro = temaUvidaNotifier.value == 2 || temaUvidaNotifier.value == 10; final Color colorCorreo = esClaro ? const Color(0xFF0B3D91) : Colors.white; return Scaffold(appBar: AppBar(title: const Text('Mi Perfil'), actions: [PopupMenuButton<String>(tooltip: 'Menú', icon: const Icon(Icons.more_vert), onSelected: (v){ if(v=='tema') mostrarTemasUvida(context); if(v=='acerca') mostrarAcercaDeUvida(context); }, itemBuilder: (_) => const [PopupMenuItem(value: 'tema', child: Text('Apariencia / Tema')), PopupMenuItem(value: 'acerca', child: Text('Acerca de...'))])]), body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [ GestureDetector(onTap: onCambiarFoto, child: Stack(children: [CircleAvatar(radius: 55, backgroundImage: fotoPath != null ? FileImage(File(fotoPath!)) : null, child: fotoPath == null ? const Icon(Icons.person, size: 55) : null,), Positioned(bottom: 0, right: 0, child: Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: uvidaGreen, shape: BoxShape.circle,), child: const Icon(Icons.camera_alt, color: Colors.white, size: 18,),),),],),), const SizedBox(height: 8), const Text('Toca la foto para cambiarla', style: TextStyle(color: Colors.grey, fontSize: 12),), const SizedBox(height: 12), Text(nombre, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),), const SizedBox(height: 8), Text('UVIDA - Unidad de Vida y Salud'), SizedBox(height: 8), Text(correo.isEmpty ? 'Sin correo agregado' : correo, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colorCorreo)), const SizedBox(height: 8), SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: onCambiarCorreo, icon: const Icon(Icons.email), label: Text(correo.isEmpty ? 'Agregar mi correo' : 'Cambiar mi correo'))), const SizedBox(height: 20), SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: onCambiarFoto, icon: const Icon(Icons.photo_camera), label: const Text('Cambiar foto de perfil'), style: ElevatedButton.styleFrom(backgroundColor: uvidaBlue, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14),),),), const SizedBox(height: 12), SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: onEditarNombre, icon: const Icon(Icons.edit), label: const Text('Cambiar mi nombre'), style: ElevatedButton.styleFrom(backgroundColor: uvidaGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14),),),), const SizedBox(height: 12), SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: onCambiarEmergencia, icon: const Icon(Icons.emergency), label: Text('Emergencia: $emergencia - Toca para cambiar'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14),),),), ],),),); } }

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
              TextField(controller: claveC, obscureText: true, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Contraseña (mínimo 6 letras)', labelStyle: TextStyle(color: Colors.white70), enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white54)), focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white)))),
              if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent))),
              const SizedBox(height: 20),
              cargando ? const CircularProgressIndicator(color: Colors.white) : ElevatedButton(onPressed: _entrar, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00A651), minimumSize: const Size(double.infinity, 50)), child: Text(registrando ? 'REGISTRARME' : 'ENTRAR', style: const TextStyle(color: Colors.white, fontSize: 16))),
              TextButton(onPressed: () => setState(() { registrando = !registrando; error = ''; }), child: Text(registrando ? 'Ya tengo cuenta, Entrar' : 'No tengo cuenta, Registrarme', style: const TextStyle(color: Colors.white))),
            ])),
          ),
        );
      },
    );
  }
}
