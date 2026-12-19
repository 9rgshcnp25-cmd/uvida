import pathlib, re
ruta = pathlib.Path("lib/main.dart")
t = ruta.read_text(encoding="utf-8")

if "temaUvidaNotifier" not in t:
    t = t.replace(
        "final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();",
        """final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
final ValueNotifier<int> temaUvidaNotifier = ValueNotifier(0);
const List<String> nombresTemasUvida = ['1 - Azul noche','2 - Negro elegante','3 - Blanco','4 - Azul real','5 - Vino','6 - Verde esmeralda','7 - Morado imperial','8 - Gris grafito','9 - Turquesa','10 - Cafe clasico','11 - Azul cielo','12 - Dorado elegante'];
const List<String> descTemasUvida = ['Fondo azul noche, Predeterminado','Fondo negro, Superficies grises','Fondo claro, Texto oscuro','Azul intenso, Acentos dorados','Vino, Acentos dorados','Verde profundo, Acentos esmeralda','Morado profundo, Acentos violeta','Gris grafito, Acentos ambar','Turquesa profundo, Acentos cian','Cafe calido, Acentos arena','Fondo claro, Acentos azul cielo','Negro profundo, Acentos oro'];
ThemeData temaUvida(int i) {
  Color bg; Color card; Color seed; Brightness b;
  switch(i){
    case 0: bg=const Color(0xFF0A1628); card=const Color(0xFF13294B); seed=const Color(0xFF1E3A5F); b=Brightness.dark; break;
    case 1: bg=Colors.black; card=const Color(0xFF1A1A1A); seed=Colors.grey; b=Brightness.dark; break;
    case 2: bg=const Color(0xFFF6F8F7); card=Colors.white; seed=uvidaGreen; b=Brightness.light; break;
    case 3: bg=const Color(0xFF0B2A6B); card=const Color(0xFF123A8A); seed=const Color(0xFF0B2A6B); b=Brightness.dark; break;
    case 4: bg=const Color(0xFF4A0E18); card=const Color(0xFF5E1622); seed=const Color(0xFF4A0E18); b=Brightness.dark; break;
    case 5: bg=const Color(0xFF053B2A); card=const Color(0xFF0A4D36); seed=const Color(0xFF00A651); b=Brightness.dark; break;
    case 6: bg=const Color(0xFF2A0A4A); card=const Color(0xFF3A1363); seed=const Color(0xFF6A1B9A); b=Brightness.dark; break;
    case 7: bg=const Color(0xFF232323); card=const Color(0xFF333333); seed=Colors.grey; b=Brightness.dark; break;
    case 8: bg=const Color(0xFF033B3B); card=const Color(0xFF055050); seed=const Color(0xFF00BCD4); b=Brightness.dark; break;
    case 9: bg=const Color(0xFF2B1D14); card=const Color(0xFF3E2A1D); seed=const Color(0xFF6D4C41); b=Brightness.dark; break;
    case 10: bg=const Color(0xFFE3F2FD); card=Colors.white; seed=const Color(0xFF03A9F4); b=Brightness.light; break;
    case 11: bg=const Color(0xFF0A0A0A); card=const Color(0xFF1A1A1A); seed=const Color(0xFFD4AF37); b=Brightness.dark; break;
    default: bg=const Color(0xFF0A1628); card=const Color(0xFF13294B); seed=const Color(0xFF1E3A5F); b=Brightness.dark; break;
  }
  return ThemeData(useMaterial3: true, brightness: b, scaffoldBackgroundColor: bg, cardColor: card, colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: b), appBarTheme: AppBarTheme(backgroundColor: bg, foregroundColor: b==Brightness.dark?Colors.white:Colors.black), dialogTheme: const DialogThemeData(backgroundColor: Colors.white));
}
Future<void> guardarTemaUvida(int v) async { temaUvidaNotifier.value=v; final p=await SharedPreferences.getInstance(); await p.setInt('tema_uvida', v); }
void mostrarTemasUvida(BuildContext ctx) {
  showModalBottomSheet(context: ctx, isScrollControlled: true, builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [const Padding(padding: EdgeInsets.all(16), child: Text('Elige tu tema favorito. Se aplica al instante y se recuerda la proxima vez que abras UVIDA. Sin reiniciar.', style: TextStyle(fontWeight: FontWeight.bold))), Flexible(child: ListView.builder(shrinkWrap: true, itemCount: 12, itemBuilder: (_, i) => RadioListTile<int>(value: i, groupValue: temaUvidaNotifier.value, title: Text(nombresTemasUvida[i]), subtitle: Text(descTemasUvida[i]), onChanged: (v){ if(v!=null) guardarTemaUvida(v); Navigator.pop(c); }))), const SizedBox(height: 12)])));
}
void mostrarAcercaDeUvida(BuildContext ctx) {
  showDialog(context: ctx, builder: (d) => AlertDialog(backgroundColor: Colors.white, title: const Text('Acerca de...', style: TextStyle(color: Colors.black)), content: const SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('UVIDA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)), SizedBox(height: 4), Text('Unidad de Vida y Salud', style: TextStyle(color: Colors.black)), SizedBox(height: 12), Text('Desarrollado por:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)), Text('Pastor Uriel Campos', style: TextStyle(color: Colors.black)), Text('San Jose, Costa Rica', style: TextStyle(color: Colors.black)), SizedBox(height: 8), Text('Version 1.0', style: TextStyle(color: Colors.black)), SizedBox(height: 8), Text('Salud, Medicamentos, Dinero, Compras y Citas en un solo lugar.', style: TextStyle(color: Colors.black))])), actions: [TextButton(onPressed: ()=>Navigator.pop(d), child: const Text('Cerrar'))]));
}
""")

# Cargar tema guardado
t = t.replace("correo = p.getString('correo_usuario')", "correo = p.getString('correo_usuario')")
if "tema_uvida" not in t or "temaUvidaNotifier.value =" not in t:
    t = t.replace("cargando = false;", "cargando = false; temaUvidaNotifier.value = p.getInt('tema_uvida') ?? 0;")

# MaterialApp escucha el tema
t = t.replace("return MaterialApp(", "return ValueListenableBuilder<int>(valueListenable: temaUvidaNotifier, builder: (context, temaIdx, _) => MaterialApp(")
# Reemplazar el theme viejo por el tema elegido - solo el primer ThemeData del MaterialApp
t = re.sub(r"theme: ThemeData\(.*?\),\s*scaffoldBackgroundColor", "theme: temaUvida(temaIdx), scaffoldBackgroundColor", t, count=1, flags=re.S)
# Cerrar el ValueListenableBuilder: el home termina con ), ); -> cambiar el ultimo cierre de MaterialApp
# Buscamos el bloque home: MainScreen( ... ), ); y lo cerramos con )), );
t = t.replace("        onCambiarFoto: _cambiarFoto,\n      ),\n    );", "        onCambiarFoto: _cambiarFoto,\n      ),\n    ));")

# Tres puntitos en Mi Perfil: AppBar de PerfilPage
if "mostrarTemasUvida" not in t.split("class PerfilPage")[1].split("class ")[0] if "class PerfilPage" in t else True:
    t = t.replace(
        "appBar: AppBar(title: const Text('Mi Perfil')),",
        """appBar: AppBar(title: const Text('Mi Perfil'), actions: [PopupMenuButton<String>(icon: const Icon(Icons.more_vert), onSelected: (v){ if(v=='tema') mostrarTemasUvida(context); if(v=='acerca') mostrarAcercaDeUvida(context); }, itemBuilder: (_) => const [PopupMenuItem(value: 'tema', child: Text('Apariencia / Tema')), PopupMenuItem(value: 'acerca', child: Text('Acerca de...'))])]),"""
    )

ruta.write_text(t, encoding="utf-8")
print("LISTO - 12 temas en tres puntitos")