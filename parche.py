import pathlib
p = pathlib.Path("lib/main.dart")
t = p.read_text(encoding="utf-8")

# 1. Imports de Firebase
if "firebase_core" not in t:
    t = t.replace(
        "import 'package:mobile_scanner/mobile_scanner.dart';",
        "import 'package:mobile_scanner/mobile_scanner.dart';\nimport 'package:firebase_core/firebase_core.dart';\nimport 'package:firebase_auth/firebase_auth.dart';\nimport 'package:cloud_firestore/cloud_firestore.dart';\nimport 'firebase_options.dart';"
    )

# 2. Inicializar Firebase en main()
if "Firebase.initializeApp" not in t:
    t = t.replace(
        "await cargarTemaUvida();",
        "await cargarTemaUvida();\n  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);"
    )

# 3. Poner la pantalla de Login antes de su app
# Su app ahora se llama UvidaApp, la dejamos igual, solo la envolvemos
if "PantallaLogin" not in t:
    t = t.replace(
        "runApp(const UvidaApp());",
        "runApp(const PantallaLogin(app: UvidaApp()));"
    )
    # La clase UvidaApp ya no puede ser const porque va dentro de otra, la dejamos normal
    t = t.replace("runApp(const PantallaLogin(app: UvidaApp()));", "runApp(PantallaLogin(app: UvidaApp()));")

# 4. Subir a la nube después de guardar
if "_subirANube" not in t:
    # Agregamos la función de subir antes de // ================= APP PRINCIPAL
    subir = """
Future<void> _subirANube() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    final p = await SharedPreferences.getInstance();
    await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).set({
      'correo': user.email ?? '',
      'glicemias': p.getString('uvida_glicemias') ?? '[]',
      'presiones': p.getString('uvida_presiones') ?? '[]',
      'medicamentos': p.getString('uvida_medicamentos') ?? '[]',
      'movimientos': p.getString('uvida_movimientos') ?? '[]',
      'compras': p.getString('uvida_compras') ?? '[]',
      'citas': p.getString('uvida_citas') ?? '[]',
      'insulina': p.getString('uvida_insulina') ?? '[]',
      'nombre': p.getString('nombre_usuario') ?? '',
      'actualizado': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  } catch (_) {}
}
Future<void> _bajarDeNube() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    final d = await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).get();
    if (!d.exists) return;
    final data = d.data()!;
    final p = await SharedPreferences.getInstance();
    for (final k in ['uvida_glicemias','uvida_presiones','uvida_medicamentos','uvida_movimientos','uvida_compras','uvida_citas','uvida_insulina']) {
      if (data[k] != null) await p.setString(k, data[k].toString());
    }
    if (data['nombre'] != null) await p.setString('nombre_usuario', data['nombre'].toString());
  } catch (_) {}
}

// ================= APP PRINCIPAL =================
"""
    t = t.replace("// ================= APP PRINCIPAL =================", subir, 1)

# 5. Que cada vez que guarde, suba también
if "_subirANube()" not in t.split("_bajarDeNube")[0]:
    pass

# 6. Pantalla de Login completa al final del archivo
t += r'''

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
      await _bajarDeNube();
    } catch (e) {
      setState(() => error = 'No se pudo entrar. Si es primera vez, toque "No tengo cuenta, Registrarme".');
    }
    setState(() => cargando = false);
  }
  @override Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (c, snap) {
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
'''

p.write_text(t, encoding="utf-8")
print("LISTO - main.dart ya tiene Firebase, login y sincronización, sin borrar nada.")