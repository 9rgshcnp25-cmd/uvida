import pathlib
ruta = pathlib.Path("lib/main.dart")
t = ruta.read_text(encoding="utf-8")
viejo = "appBar: AppBar(title: const Text('Mi Perfil')),"
nuevo = "appBar: AppBar(title: const Text('Mi Perfil'), actions: [PopupMenuButton<String>(icon: const Icon(Icons.more_vert), onSelected: (v){ if(v=='tema') mostrarTemasUvida(context); if(v=='acerca') mostrarAcercaDeUvida(context); }, itemBuilder: (_) => const [PopupMenuItem(value: 'tema', child: Text('Apariencia / Tema')), PopupMenuItem(value: 'acerca', child: Text('Acerca de...'))])]),"
if viejo in t:
    t = t.replace(viejo, nuevo)
    print("PUNTITOS PUESTOS")
else:
    print("NO ENCONTRE LA BARRA - YA ESTAN O CAMBIO EL TEXTO")
ruta.write_text(t, encoding="utf-8")