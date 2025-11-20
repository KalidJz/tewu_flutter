import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AjustesPage extends StatefulWidget {
  const AjustesPage({Key? key}) : super(key: key);

  @override
  State<AjustesPage> createState() => _AjustesPageState();
}

class _AjustesPageState extends State<AjustesPage> {
  // ==============================
  // VARIABLES
  // ==============================
  String nombreTienda = "Tewu";
  String direccion = "C. Estudiante";
  String telefono = "55-1234-5678";

  bool modoOscuro = false;
  bool sonido = true;
  bool vibracion = true;

  double tamanoFuente = 1.0;

  @override
  void initState() {
    super.initState();
    cargarPreferencias();
  }

  // ==============================
  // CARGAR PREFERENCIAS
  // ==============================
  Future<void> cargarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      nombreTienda = prefs.getString('nombreTienda') ?? "Tewu";
      direccion = prefs.getString('direccion') ?? "C. Estudiante";
      telefono = prefs.getString('telefono') ?? "55-1234-5678";

      modoOscuro = prefs.getBool('modoOscuro') ?? false;
      sonido = prefs.getBool('sonido') ?? true;
      vibracion = prefs.getBool('vibracion') ?? true;

      tamanoFuente = prefs.getDouble('tamanoFuente') ?? 1.0;
    });
  }

  // ==============================
  // GUARDAR PREFERENCIAS
  // ==============================
  Future<void> guardarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('nombreTienda', nombreTienda);
    await prefs.setString('direccion', direccion);
    await prefs.setString('telefono', telefono);

    await prefs.setDouble('tamanoFuente', tamanoFuente);
    await prefs.setBool('modoOscuro', modoOscuro);
    await prefs.setBool('sonido', sonido);
    await prefs.setBool('vibracion', vibracion);
  }

  // ==============================
  // MODAL PARA EDITAR CAMPOS
  // ==============================
  void editarCampo(String titulo, String valorActual, Function(String) onSave) {
    final controller = TextEditingController(text: valorActual);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Editar $titulo"),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: titulo),
        ),
        actions: [
          TextButton(
            child: const Text("Cancelar"),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            child: const Text("Guardar"),
            onPressed: () {
              onSave(controller.text);
              guardarPreferencias();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            const Text(
              "Ajustes del Sistema",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E3440),
              ),
            ),
            const SizedBox(height: 24),

            // ==============================
            // SECCIÓN: NEGOCIO
            // ==============================
            _buildSectionTitle("Información del Negocio"),
            _buildCard(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.store),
                    title: const Text("Nombre de la tienda"),
                    subtitle: Text(nombreTienda),
                    trailing: const Icon(Icons.edit),
                    onTap: () => editarCampo(
                      "Nombre de la tienda",
                      nombreTienda,
                      (v) => setState(() => nombreTienda = v),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.room),
                    title: const Text("Dirección"),
                    subtitle: Text(direccion),
                    trailing: const Icon(Icons.edit),
                    onTap: () => editarCampo(
                      "Dirección",
                      direccion,
                      (v) => setState(() => direccion = v),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.phone),
                    title: const Text("Teléfono"),
                    subtitle: Text(telefono),
                    trailing: const Icon(Icons.edit),
                    onTap: () => editarCampo(
                      "Teléfono",
                      telefono,
                      (v) => setState(() => telefono = v),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ==============================
            // PERSONALIZACIÓN
            // ==============================
            _buildSectionTitle("Personalización"),
            _buildCard(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text("Modo oscuro"),
                    secondary: const Icon(Icons.dark_mode),
                    value: modoOscuro,
                    onChanged: (v) {
                      setState(() => modoOscuro = v);
                      guardarPreferencias();
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.format_size),
                    title: const Text("Tamaño de texto"),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Slider(
                      value: tamanoFuente,
                      min: 0.8,
                      max: 1.4,
                      divisions: 6,
                      label: "${(tamanoFuente * 100).toInt()}%",
                      onChanged: (v) {
                        setState(() => tamanoFuente = v);
                        guardarPreferencias();
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ==============================
            // SONIDO Y VIBRACIÓN
            // ==============================
            _buildSectionTitle("Preferencias de Interacción"),
            _buildCard(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text("Sonido"),
                    secondary: const Icon(Icons.volume_up),
                    value: sonido,
                    onChanged: (v) {
                      setState(() => sonido = v);
                      guardarPreferencias();
                    },
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text("Vibración"),
                    secondary: const Icon(Icons.vibration),
                    value: vibracion,
                    onChanged: (v) {
                      setState(() => vibracion = v);
                      guardarPreferencias();
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ==============================
            // SISTEMA (SIN ICONOS)
            // ==============================
            _buildSectionTitle("Sistema"),
            _buildCard(
              child: Column(
                children: const [
                  ListTile(
                    leading: Icon(Icons.security),
                    title: Text("Privacidad y permisos"),
                  ),
                  Divider(),
                  ListTile(
                    leading: Icon(Icons.cloud),
                    title: Text("Respaldo en la nube"),
                  ),
                  Divider(),
                  ListTile(
                    leading: Icon(Icons.info),
                    title: Text("Acerca de"),
                    subtitle: Text("Versión 1.1.0"),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ==============================
  // WIDGETS REUTILIZABLES
  // ==============================
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Color(0xFF4C566A),
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
