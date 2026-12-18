import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

void main() {
  runApp(const UvidaApp());
}

const Color uvidaGreen = Color(0xFF00A651);
const Color uvidaBlue = Color(0xFF0066CC);
const Color bgColor = Color(0xFFF6F8F7);
final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

// ================= MODELOS =================

class Glicemia {
  final String fecha;
  final String hora;
  final int valor;
  final String momento;
  Glicemia({
    required this.fecha,
    required this.hora,
    required this.valor,
    required this.momento,
  });
}

class Presion {
  final String fecha;
  final String hora;
  final int alta;
  final int baja;
  final int pulso;
  Presion({
    required this.fecha,
    required this.hora,
    required this.alta,
    required this.baja,
    required this.pulso,
  });
}

class Medicamento {
  String nombre;
  String dosis;
  String hora;
  String codigo;
  bool tomado;
  Medicamento({
    required this.nombre,
    required this.dosis,
    required this.hora,
    this.codigo = '',
    this.tomado = false,
  });
}

class Movimiento {
  String concepto;
  double monto;
  bool esIngreso;
  String fecha;
  Movimiento({
    required this.concepto,
    required this.monto,
    required this.esIngreso,
    required this.fecha,
  });
}

class Compra {
  String nombre;
  String codigo;
  bool comprado;
  Compra({required this.nombre, this.codigo = '', this.comprado = false});
}

class Cita {
  String titulo;
  String fecha;
  String lugar;
  String tipoLugar;
  Cita({
    required this.titulo,
    required this.fecha,
    required this.lugar,
    required this.tipoLugar,
  });
}

// ================= PANTALLA DE ESCANEAR =================

class ScanPage extends StatelessWidget {
  final String titulo;
  const ScanPage({super.key, required this.titulo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titulo),
        backgroundColor: uvidaGreen,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                final codigo = barcodes.first.rawValue;
                if (codigo != null && codigo.isNotEmpty) {
                  Navigator.pop(context, codigo);
                }
              }
            },
          ),
          Align(
            alignment: Alignment.center,
            child: Container(
              width: 280,
              height: 180,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 3),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Apunte la cámara al código de barras del producto',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================= APP PRINCIPAL =================

class UvidaApp extends StatefulWidget {
  const UvidaApp({super.key});
  @override
  State<UvidaApp> createState() => _UvidaAppState();
}

class _UvidaAppState extends State<UvidaApp> {
  String nombre = "Bienvenido";
  String emergencia = "911";
  String? fotoPath;
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      nombre = p.getString('nombre_usuario') ?? "Bienvenido";
      emergencia = p.getString('numero_emergencia') ?? "911";
      fotoPath = p.getString('foto_perfil');
      cargando = false;
    });
  }

  Future<void> _preguntarNombre() async {
    final ctx = navKey.currentContext;
    if (ctx == null) return;
    final ctrl = TextEditingController(
      text: nombre == "Bienvenido" ? "" : nombre,
    );
    String? nuevo = await showDialog<String>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: const Text('Cambiar mi nombre'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Tu nombre',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                Navigator.pop(d, ctrl.text.trim());
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: uvidaGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (nuevo != null && nuevo.isNotEmpty) {
      final p = await SharedPreferences.getInstance();
      await p.setString('nombre_usuario', nuevo);
      setState(() => nombre = nuevo);
    }
  }

  Future<void> _cambiarEmergencia() async {
    final ctx = navKey.currentContext;
    if (ctx == null) return;
    final ctrl = TextEditingController(text: emergencia);
    String? nuevo = await showDialog<String>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: const Text('Número de Emergencia'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Número',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(d, ctrl.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (nuevo != null && nuevo.isNotEmpty) {
      final p = await SharedPreferences.getInstance();
      await p.setString('numero_emergencia', nuevo);
      setState(() => emergencia = nuevo);
    }
  }

  Future<void> _cambiarFoto() async {
    final ctx = navKey.currentContext;
    if (ctx == null) return;
    final opcion = await showModalBottomSheet<String>(
      context: ctx,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Tomar foto con cámara'),
              onTap: () => Navigator.pop(c, 'camara'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Elegir de galería'),
              onTap: () => Navigator.pop(c, 'galeria'),
            ),
            if (fotoPath != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Quitar foto',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () => Navigator.pop(c, 'quitar'),
              ),
          ],
        ),
      ),
    );
    if (opcion == 'quitar') {
      final p = await SharedPreferences.getInstance();
      await p.remove('foto_perfil');
      setState(() => fotoPath = null);
      return;
    }
    if (opcion == 'camara' || opcion == 'galeria') {
      final picker = ImagePicker();
      final XFile? img = await picker.pickImage(
        source: opcion == 'camara'
            ? ImageSource.camera
            : ImageSource.gallery,
        imageQuality: 70,
      );
      if (img != null) {
        final p = await SharedPreferences.getInstance();
        await p.setString('foto_perfil', img.path);
        setState(() => fotoPath = img.path);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return MaterialApp(
      navigatorKey: navKey,
      debugShowCheckedModeBanner: false,
      title: 'UVIDA',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: uvidaGreen),
        scaffoldBackgroundColor: bgColor,
      ),
      home: MainScreen(
        nombre: nombre,
        emergencia: emergencia,
        fotoPath: fotoPath,
        onEditarNombre: _preguntarNombre,
        onCambiarEmergencia: _cambiarEmergencia,
        onCambiarFoto: _cambiarFoto,
      ),
    );
  }
}

// ================= PANTALLA PRINCIPAL =================

class MainScreen extends StatefulWidget {
  final String nombre;
  final String emergencia;
  final String? fotoPath;
  final VoidCallback onEditarNombre;
  final VoidCallback onCambiarEmergencia;
  final VoidCallback onCambiarFoto;

  const MainScreen({
    super.key,
    required this.nombre,
    required this.emergencia,
    required this.fotoPath,
    required this.onEditarNombre,
    required this.onCambiarEmergencia,
    required this.onCambiarFoto,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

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

  void _irA(int i) {
    setState(() => _index = i);
  }

  double get saldo {
    double total = 0;
    for (var m in movimientos) {
      if (m.esIngreso) {
        total += m.monto;
      } else {
        total -= m.monto;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        nombre: widget.nombre,
        emergencia: widget.emergencia,
        fotoPath: widget.fotoPath,
        onEditarNombre: widget.onEditarNombre,
        onCambiarFoto: widget.onCambiarFoto,
        insulinaHoy: insulinaHoy,
        onToggleInsulina: (i) {
          setState(() => insulinaHoy[i] = !insulinaHoy[i]);
        },
        glicemias: glicemias,
        saldo: saldo,
        onGoSalud: () => _irA(1),
        onGoMedicamentos: () => _irA(2),
        onGoDinero: () => _irA(3),
        onGoCompras: () => _irA(4),
        onGoCitas: () => _irA(5),
        scrollController: _scroll,
      ),
      SaludPage(
        glicemias: glicemias,
        presiones: presiones,
        onAddGlicemia: (g) => setState(() => glicemias.insert(0, g)),
        onAddPresion: (p) => setState(() => presiones.insert(0, p)),
        onDeleteGlicemia: (i) => setState(() => glicemias.removeAt(i)),
        onDeletePresion: (i) => setState(() => presiones.removeAt(i)),
      ),
      MedicamentosPage(
        medicamentos: medicamentos,
        onAdd: (m) => setState(() => medicamentos.add(m)),
        onToggle: (i) =>
            setState(() => medicamentos[i].tomado = !medicamentos[i].tomado),
        onDelete: (i) => setState(() => medicamentos.removeAt(i)),
      ),
      DineroPage(
        movimientos: movimientos,
        saldo: saldo,
        onAdd: (m) => setState(() => movimientos.insert(0, m)),
        onDelete: (i) => setState(() => movimientos.removeAt(i)),
      ),
      ComprasPage(
        compras: compras,
        onAdd: (c) => setState(() => compras.add(c)),
        onToggle: (i) =>
            setState(() => compras[i].comprado = !compras[i].comprado),
        onDelete: (i) => setState(() => compras.removeAt(i)),
      ),
      CitasPage(
        citas: citas,
        onAdd: (c) => setState(() => citas.add(c)),
        onDelete: (i) => setState(() => citas.removeAt(i)),
      ),
      PerfilPage(
        nombre: widget.nombre,
        emergencia: widget.emergencia,
        fotoPath: widget.fotoPath,
        onEditarNombre: widget.onEditarNombre,
        onCambiarEmergencia: widget.onCambiarEmergencia,
        onCambiarFoto: widget.onCambiarFoto,
      ),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: uvidaGreen.withOpacity(0.15),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite),
            label: 'Salud',
          ),
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication),
            label: 'Medicamentos',
          ),
          NavigationDestination(
            icon: Icon(Icons.attach_money),
            selectedIcon: Icon(Icons.attach_money),
            label: 'Dinero',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            selectedIcon: Icon(Icons.shopping_cart),
            label: 'Compras',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today),
            label: 'Citas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

// ================= INICIO - NO SE TOCA, ESTABA BIEN =================

class HomePage extends StatelessWidget {
  final String nombre;
  final String emergencia;
  final String? fotoPath;
  final VoidCallback onEditarNombre;
  final VoidCallback onCambiarFoto;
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
    required this.fotoPath,
    required this.onEditarNombre,
    required this.onCambiarFoto,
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

  Widget _avatar() {
    if (fotoPath != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Image.file(
          File(fotoPath!),
          width: 52,
          height: 52,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Image.asset(
          'assets/logo.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.favorite, color: uvidaGreen),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int puestas = insulinaHoy.where((e) => e).length;
    final List<String> horas = [
      '7:00 AM - Transparente',
      '7:00 AM - Lechosa',
      '1:00 PM - Transparente',
      '7:00 PM - Transparente',
      '7:00 PM - Lechosa',
    ];
    return SingleChildScrollView(
      controller: scrollController,
      child: Column(
        children: [
          GestureDetector(
            onTap: onEditarNombre,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [uvidaGreen, uvidaBlue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _avatar(),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'UVIDA',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Unidad de Vida y Salud',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: onEditarNombre,
                        icon: const Icon(Icons.edit, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Hola, $nombre',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Icon(Icons.edit, color: Colors.white70, size: 20),
                    ],
                  ),
                  const Text(
                    'Toca aquí para editar tu nombre',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6E8D8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '₡${saldo.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Saldo actual',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: onGoDinero,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: uvidaGreen,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Ver Dinero'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _MenuCard(
                  icon: Icons.bloodtype,
                  color: Colors.blue,
                  titulo: 'Insulina de Hoy',
                  subtitulo: '$puestas de 5 puestas - Toca para ver abajo',
                  onTap: () {
                    scrollController.animateTo(
                      scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOut,
                    );
                  },
                ),
                _MenuCard(
                  icon: Icons.medication,
                  color: Colors.green,
                  titulo: 'Medicamentos',
                  subtitulo: 'Toca para abrir',
                  onTap: onGoMedicamentos,
                ),
                _MenuCard(
                  icon: Icons.favorite,
                  color: Colors.red,
                  titulo: 'Mi Salud - Glicemia y Presión',
                  subtitulo: glicemias.isEmpty
                      ? 'Sin registros - Toca para agregar'
                      : 'Glicemia: ${glicemias.first.valor} mg/dL',
                  onTap: onGoSalud,
                ),
                _MenuCard(
                  icon: Icons.attach_money,
                  color: Colors.green,
                  titulo: 'Dinero',
                  subtitulo: 'Toca para abrir',
                  onTap: onGoDinero,
                ),
                _MenuCard(
                  icon: Icons.shopping_cart,
                  color: Colors.orange,
                  titulo: 'Compras',
                  subtitulo: 'Toca para abrir',
                  onTap: onGoCompras,
                ),
                _MenuCard(
                  icon: Icons.calendar_today,
                  color: Colors.purple,
                  titulo: 'Citas',
                  subtitulo: 'Toca para abrir',
                  onTap: onGoCitas,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '¿Emergencia?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.red,
                        ),
                      ),
                      Text(
                        'Llamar a Emergencias $emergencia',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: () =>
                            launchUrl(Uri.parse('tel:$emergencia')),
                        icon: const Icon(Icons.emergency),
                        label: Text('LLAMAR $emergencia'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Insulina de hoy - toque para marcar',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...List.generate(
                  5,
                  (i) => Card(
                    child: CheckboxListTile(
                      title: Text(horas[i]),
                      value: insulinaHoy[i],
                      onChanged: (_) => onToggleInsulina(i),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
  const _MenuCard({
    required this.icon,
    required this.color,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.15),
          child: Icon(icon, color: color),
        ),
        title: Text(
          titulo,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitulo),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onTap,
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
  const SaludPage({
    super.key,
    required this.glicemias,
    required this.presiones,
    required this.onAddGlicemia,
    required this.onAddPresion,
    required this.onDeleteGlicemia,
    required this.onDeletePresion,
  });
  @override
  State<SaludPage> createState() => _SaludPageState();
}

class _SaludPageState extends State<SaludPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  String estadoGlicemia(int v) {
    if (v < 70) return 'BAJA';
    if (v <= 140) return 'NORMAL';
    if (v <= 180) return 'ALTA';
    return 'MUY ALTA';
  }

  Color colorGlicemia(int v) {
    if (v < 70) return Colors.blue;
    if (v <= 140) return Colors.green;
    if (v <= 180) return Colors.orange;
    return Colors.red;
  }

  String estadoPresion(int a, int b) {
    if (a < 120 && b < 80) return 'NORMAL';
    if (a < 130 && b < 85) return 'NORMAL ALTA';
    if (a < 140 && b < 90) return 'ALTA';
    return 'MUY ALTA';
  }

  Color colorPresion(int a, int b) {
    if (a < 120 && b < 80) return Colors.green;
    if (a < 130 && b < 85) return Colors.teal;
    if (a < 140 && b < 90) return Colors.orange;
    return Colors.red;
  }

  void _addGlicemia() {
    final valorC = TextEditingController();
    String momento = 'Antes de comer';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nueva Glicemia'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: valorC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Valor mg/dL Ej: 110',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: momento,
              items: const [
                DropdownMenuItem(
                  value: 'Antes de comer',
                  child: Text('Antes de comer'),
                ),
                DropdownMenuItem(
                  value: 'Después de comer',
                  child: Text('Después de comer'),
                ),
                DropdownMenuItem(
                  value: 'En ayunas',
                  child: Text('En ayunas'),
                ),
                DropdownMenuItem(
                  value: 'Antes de dormir',
                  child: Text('Antes de dormir'),
                ),
              ],
              onChanged: (v) => momento = v ?? momento,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (valorC.text.isNotEmpty) {
                widget.onAddGlicemia(
                  Glicemia(
                    fecha:
                        '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                    hora: TimeOfDay.now().format(context),
                    valor: int.tryParse(valorC.text) ?? 0,
                    momento: momento,
                  ),
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _addPresion() {
    final altaC = TextEditingController();
    final bajaC = TextEditingController();
    final pulsoC = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nueva Presión Arterial'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: altaC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Alta (Ej: 120)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: bajaC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Baja (Ej: 80)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pulsoC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Pulso (Ej: 72)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (altaC.text.isNotEmpty && bajaC.text.isNotEmpty) {
                widget.onAddPresion(
                  Presion(
                    fecha:
                        '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                    hora: TimeOfDay.now().format(context),
                    alta: int.tryParse(altaC.text) ?? 0,
                    baja: int.tryParse(bajaC.text) ?? 0,
                    pulso: int.tryParse(pulsoC.text) ?? 0,
                  ),
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Salud'),
        backgroundColor: Colors.white,
        bottom: TabBar(
          controller: _tab,
          labelColor: uvidaGreen,
          tabs: const [
            Tab(icon: Icon(Icons.bloodtype), text: 'Glicemia'),
            Tab(icon: Icon(Icons.monitor_heart), text: 'Presión'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bloodtype, color: Colors.orange, size: 40),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Última Glicemia',
                          style: TextStyle(color: Colors.grey),
                        ),
                        Text(
                          widget.glicemias.isEmpty
                              ? '--'
                              : '${widget.glicemias.first.valor} mg/dL',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _addGlicemia,
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: uvidaGreen,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: widget.glicemias.isEmpty
                    ? const Center(child: Text('No hay registros todavía.'))
                    : ListView.builder(
                        itemCount: widget.glicemias.length,
                        itemBuilder: (c, i) {
                          final g = widget.glicemias[i];
                          final col = colorGlicemia(g.valor);
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: col.withOpacity(0.15),
                                child: Icon(Icons.bloodtype, color: col),
                              ),
                              title: Text(
                                '${g.valor} mg/dL - ${estadoGlicemia(g.valor)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: col,
                                ),
                              ),
                              subtitle: Text(
                                '${g.fecha}  ${g.hora}  •  ${g.momento}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.grey,
                                ),
                                onPressed: () => widget.onDeleteGlicemia(i),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.monitor_heart,
                      color: Colors.red,
                      size: 40,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Última Presión',
                          style: TextStyle(color: Colors.grey),
                        ),
                        Text(
                          widget.presiones.isEmpty
                              ? '--'
                              : '${widget.presiones.first.alta}/${widget.presiones.first.baja}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _addPresion,
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: widget.presiones.isEmpty
                    ? const Center(child: Text('No hay registros todavía.'))
                    : ListView.builder(
                        itemCount: widget.presiones.length,
                        itemBuilder: (c, i) {
                          final p = widget.presiones[i];
                          final col = colorPresion(p.alta, p.baja);
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: col.withOpacity(0.15),
                                child: Icon(Icons.monitor_heart, color: col),
                              ),
                              title: Text(
                                '${p.alta}/${p.baja}  •  Pulso ${p.pulso}  - ${estadoPresion(p.alta, p.baja)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: col,
                                ),
                              ),
                              subtitle: Text('${p.fecha}  ${p.hora}'),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.grey,
                                ),
                                onPressed: () => widget.onDeletePresion(i),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ================= MEDICAMENTOS - CORREGIDO CON ESCANEAR =================

class MedicamentosPage extends StatelessWidget {
  final List<Medicamento> medicamentos;
  final Function(Medicamento) onAdd;
  final Function(int) onToggle;
  final Function(int) onDelete;
  const MedicamentosPage({
    super.key,
    required this.medicamentos,
    required this.onAdd,
    required this.onToggle,
    required this.onDelete,
  });

  Future<void> _escanear(BuildContext context) async {
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const ScanPage(titulo: 'Escanear Medicamento'),
      ),
    );
    if (codigo == null || codigo.isEmpty) return;
    if (!context.mounted) return;
    final n = TextEditingController(text: 'Medicamento $codigo');
    final d = TextEditingController();
    final h = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Medicamento Escaneado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Código: $codigo', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: n,
              decoration: const InputDecoration(
                labelText: 'Nombre del medicamento',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: d,
              decoration: const InputDecoration(
                labelText: 'Dosis Ej: 500mg',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: h,
              decoration: const InputDecoration(
                labelText: 'Hora Ej: 7:00 AM',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (n.text.isNotEmpty) {
                onAdd(
                  Medicamento(
                    nombre: n.text,
                    dosis: d.text,
                    hora: h.text,
                    codigo: codigo,
                  ),
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _agregarManual(BuildContext context) {
    final n = TextEditingController();
    final d = TextEditingController();
    final h = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nuevo Medicamento'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: n,
              decoration: const InputDecoration(
                labelText: 'Nombre Ej: Metformina',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: d,
              decoration: const InputDecoration(
                labelText: 'Dosis Ej: 500mg',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: h,
              decoration: const InputDecoration(
                labelText: 'Hora Ej: 7:00 AM',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (n.text.isNotEmpty) {
                onAdd(Medicamento(nombre: n.text, dosis: d.text, hora: h.text));
                Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicamentos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Escanear medicamento',
            onPressed: () => _escanear(context),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'scan_med',
            onPressed: () => _escanear(context),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            tooltip: 'Escanear producto',
            child: const Icon(Icons.qr_code_scanner),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'add_med',
            onPressed: () => _agregarManual(context),
            backgroundColor: uvidaGreen,
            foregroundColor: Colors.white,
            child: const Icon(Icons.add),
          ),
        ],
      ),
      body: medicamentos.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Sin medicamentos.\nToque + para agregar o el botón azul para ESCANEAR.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ),
            )
          : ListView.builder(
              itemCount: medicamentos.length,
              itemBuilder: (c, i) {
                final m = medicamentos[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: ListTile(
                    leading: Checkbox(
                      value: m.tomado,
                      onChanged: (_) => onToggle(i),
                    ),
                    title: Text(
                      m.nombre,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        decoration: m.tomado
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      '${m.dosis} • ${m.hora} • ${m.tomado ? "Tomado ✓" : "Pendiente"}${m.codigo.isNotEmpty ? "\nCódigo: ${m.codigo}" : ""}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => onDelete(i),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ================= DINERO =================

class DineroPage extends StatelessWidget {
  final List<Movimiento> movimientos;
  final double saldo;
  final Function(Movimiento) onAdd;
  final Function(int) onDelete;
  const DineroPage({
    super.key,
    required this.movimientos,
    required this.saldo,
    required this.onAdd,
    required this.onDelete,
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dinero')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final c = TextEditingController();
          final m = TextEditingController();
          bool ingreso = true;
          showDialog(
            context: context,
            builder: (_) => StatefulBuilder(
              builder: (ctx, setS) => AlertDialog(
                title: const Text('Nuevo Movimiento'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Ingreso'),
                            selected: ingreso,
                            onSelected: (_) => setS(() => ingreso = true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Gasto'),
                            selected: !ingreso,
                            onSelected: (_) => setS(() => ingreso = false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: c,
                      decoration: const InputDecoration(
                        labelText: 'Concepto Ej: Pensión',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: m,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Monto ₡ Ej: 50000',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (c.text.isNotEmpty && m.text.isNotEmpty) {
                        onAdd(
                          Movimiento(
                            concepto: c.text,
                            monto: double.tryParse(m.text) ?? 0,
                            esIngreso: ingreso,
                            fecha:
                                '${DateTime.now().day}/${DateTime.now().month}',
                          ),
                        );
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Guardar'),
                  ),
                ],
              ),
            ),
          );
        },
        backgroundColor: uvidaGreen,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            decoration: BoxDecoration(
              color: uvidaGreen,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text(
                  'Saldo Actual',
                  style: TextStyle(color: Colors.white70),
                ),
                Text(
                  '₡${saldo.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: movimientos.isEmpty
                ? const Center(
                    child: Text(
                      'Sin movimientos.\nToque + para agregar ingreso o gasto.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    itemCount: movimientos.length,
                    itemBuilder: (c, i) {
                      final mv = movimientos[i];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: mv.esIngreso
                                ? Colors.green.withOpacity(0.15)
                                : Colors.red.withOpacity(0.15),
                            child: Icon(
                              mv.esIngreso
                                  ? Icons.arrow_upward
                                  : Icons.arrow_downward,
                              color: mv.esIngreso ? Colors.green : Colors.red,
                            ),
                          ),
                          title: Text(
                            mv.concepto,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(mv.fecha),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${mv.esIngreso ? "+" : "-"}₡${mv.monto.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: mv.esIngreso
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                ),
                                onPressed: () => onDelete(i),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ================= COMPRAS - CORREGIDO CON ESCANEAR =================

class ComprasPage extends StatelessWidget {
  final List<Compra> compras;
  final Function(Compra) onAdd;
  final Function(int) onToggle;
  final Function(int) onDelete;
  const ComprasPage({
    super.key,
    required this.compras,
    required this.onAdd,
    required this.onToggle,
    required this.onDelete,
  });

  Future<void> _escanear(BuildContext context) async {
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const ScanPage(titulo: 'Escanear Producto'),
      ),
    );
    if (codigo == null || codigo.isEmpty) return;
    if (!context.mounted) return;
    final c = TextEditingController(text: 'Producto $codigo');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Producto Escaneado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Código: $codigo', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: c,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nombre del producto',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (c.text.isNotEmpty) {
                onAdd(Compra(nombre: c.text, codigo: codigo));
                Navigator.pop(context);
              }
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
  }

  void _agregarManual(BuildContext context) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Agregar a la lista'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Ej: Leche, Pan, Huevos',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (c.text.isNotEmpty) {
                onAdd(Compra(nombre: c.text));
                Navigator.pop(context);
              }
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compras'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Escanear producto',
            onPressed: () => _escanear(context),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'scan_compra',
            onPressed: () => _escanear(context),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            tooltip: 'Escanear producto',
            child: const Icon(Icons.qr_code_scanner),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'add_compra',
            onPressed: () => _agregarManual(context),
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            child: const Icon(Icons.add),
          ),
        ],
      ),
      body: compras.isEmpty
          ? const Center(
              child: Text(
                'Lista vacía.\nToque + para agregar o el botón azul para ESCANEAR.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            )
          : ListView.builder(
              itemCount: compras.length,
              itemBuilder: (c, i) {
                final cp = compras[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: CheckboxListTile(
                    value: cp.comprado,
                    onChanged: (_) => onToggle(i),
                    title: Text(
                      cp.nombre,
                      style: TextStyle(
                        decoration: cp.comprado
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: cp.codigo.isNotEmpty
                        ? Text('Código: ${cp.codigo}')
                        : null,
                    secondary: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => onDelete(i),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ================= CITAS - CORREGIDO CON EBAIS, CLINICA, HOSPITAL =================

class CitasPage extends StatelessWidget {
  final List<Cita> citas;
  final Function(Cita) onAdd;
  final Function(int) onDelete;
  const CitasPage({
    super.key,
    required this.citas,
    required this.onAdd,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Citas')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final t = TextEditingController();
          final f = TextEditingController();
          final l = TextEditingController();
          String tipoLugar = 'EBAIS';
          showDialog(
            context: context,
            builder: (_) => StatefulBuilder(
              builder: (ctx, setS) => AlertDialog(
                title: const Text('Nueva Cita'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: t,
                        decoration: const InputDecoration(
                          labelText: 'Ej: Doctor, Dentista',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: f,
                        decoration: const InputDecoration(
                          labelText: 'Fecha Ej: 20 Dic - 9 AM',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '¿Dónde es la cita?',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: tipoLugar,
                        items: const [
                          DropdownMenuItem(
                            value: 'EBAIS',
                            child: Text('EBAIS'),
                          ),
                          DropdownMenuItem(
                            value: 'CLINICA',
                            child: Text('CLINICA'),
                          ),
                          DropdownMenuItem(
                            value: 'HOSPITAL',
                            child: Text('HOSPITAL'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setS(() => tipoLugar = v);
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: l,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del lugar Ej: EBAIS de San José',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (t.text.isNotEmpty) {
                        onAdd(
                          Cita(
                            titulo: t.text,
                            fecha: f.text,
                            lugar: l.text,
                            tipoLugar: tipoLugar,
                          ),
                        );
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Guardar'),
                  ),
                ],
              ),
            ),
          );
        },
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: citas.isEmpty
          ? const Center(
              child: Text(
                'Sin citas agendadas.\nToque + para agregar.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            )
          : ListView.builder(
              itemCount: citas.length,
              itemBuilder: (c, i) {
                final ct = citas[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.purpleAccent,
                      child: Icon(Icons.calendar_today, color: Colors.white),
                    ),
                    title: Text(
                      ct.titulo,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${ct.tipoLugar} • ${ct.fecha}\n${ct.lugar}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.phone, color: Colors.green),
                          onPressed: () => launchUrl(Uri.parse('tel:911')),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => onDelete(i),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ================= PERFIL =================

class PerfilPage extends StatelessWidget {
  final String nombre;
  final String emergencia;
  final String? fotoPath;
  final VoidCallback onEditarNombre;
  final VoidCallback onCambiarEmergencia;
  final VoidCallback onCambiarFoto;
  const PerfilPage({
    super.key,
    required this.nombre,
    required this.emergencia,
    required this.fotoPath,
    required this.onEditarNombre,
    required this.onCambiarEmergencia,
    required this.onCambiarFoto,
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: onCambiarFoto,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundImage: fotoPath != null
                        ? FileImage(File(fotoPath!))
                        : null,
                    child: fotoPath == null
                        ? const Icon(Icons.person, size: 55)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: uvidaGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Toca la foto para cambiarla',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Text(
              nombre,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('UVIDA - Unidad de Vida y Salud'),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onCambiarFoto,
                icon: const Icon(Icons.photo_camera),
                label: const Text('Cambiar foto de perfil'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: uvidaBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onEditarNombre,
                icon: const Icon(Icons.edit),
                label: const Text('Cambiar mi nombre'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: uvidaGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onCambiarEmergencia,
                icon: const Icon(Icons.emergency),
                label: Text('Emergencia: $emergencia - Toca para cambiar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}