import 'package:flutter/material.dart';
import '../api_service.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  final ApiService api = ApiService();
  List<Usuario> usuarios = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    cargarUsuarios();
  }

  Future<void> cargarUsuarios() async {
    setState(() => loading = true);
    usuarios = await api.getUsuarios();
    setState(() => loading = false);
  }

  // ----------------------------------------------------------
  // ---------- MODAL PARA CREAR / EDITAR ----------
  // ----------------------------------------------------------
  void mostrarFormulario({Usuario? usuario}) {
    final TextEditingController codCtrl =
        TextEditingController(text: usuario?.codUsuario);
    final TextEditingController nombreCtrl =
        TextEditingController(text: usuario?.nombreCompleto);
    final TextEditingController emailCtrl =
        TextEditingController(text: usuario?.email);
    final TextEditingController passCtrl =
        TextEditingController(text: usuario?.contrasena);
    final TextEditingController rolCtrl =
        TextEditingController(text: usuario?.idRol.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(usuario == null
              ? "Registrar Usuario"
              : "Editar Usuario"),
          content: SizedBox(
            width: 350,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: codCtrl, decoration: InputDecoration(labelText: "Código Usuario")),
                TextField(controller: nombreCtrl, decoration: InputDecoration(labelText: "Nombre")),
                TextField(controller: emailCtrl, decoration: InputDecoration(labelText: "Correo")),
                TextField(controller: passCtrl, decoration: InputDecoration(labelText: "Contraseña")),
                TextField(controller: rolCtrl, decoration: InputDecoration(labelText: "Rol (ID)")),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text("Cancelar"),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: Text(usuario == null ? "Guardar" : "Actualizar"),
              onPressed: () async {
                final data = {
                  "codUsuario": codCtrl.text,
                  "nombre": nombreCtrl.text,
                  "email": emailCtrl.text,
                  "contrasena": passCtrl.text,
                  "rol": int.tryParse(rolCtrl.text) ?? 1
                };

                bool ok;

                if (usuario == null) {
                  ok = await api.crearUsuario(data);
                } else {
                  ok = await api.actualizarUsuario(usuario.id, {
                    "nombre_completo": nombreCtrl.text,
                    "email": emailCtrl.text,
                    "contrasena": passCtrl.text,
                    "rol": int.tryParse(rolCtrl.text) ?? 1,
                  });
                }

                Navigator.pop(context);

                if (ok) {
                  cargarUsuarios();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Operación exitosa")),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error en la operación")),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  // ----------------------------------------------------------
  // CONFIRMAR ELIMINACIÓN
  // ----------------------------------------------------------
  void confirmarEliminar(Usuario usuario) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Eliminar usuario"),
        content: Text("¿Eliminar a '${usuario.nombreCompleto}'?"),
        actions: [
          TextButton(
            child: const Text("Cancelar"),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Eliminar"),
            onPressed: () async {
              bool ok = await api.eliminarUsuario(usuario.id);

              Navigator.pop(context);

              if (ok) {
                cargarUsuarios();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text("Usuario '${usuario.nombreCompleto}' eliminado")),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("No se pudo eliminar")),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // UI PRINCIPAL
  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Administrar Usuarios"),
        actions: [
          IconButton(
            onPressed: cargarUsuarios,
            icon: const Icon(Icons.refresh),
          )
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () => mostrarFormulario(),
        child: const Icon(Icons.add),
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : usuarios.isEmpty
              ? const Center(child: Text("No hay usuarios registrados"))
              : ListView.builder(
                  itemCount: usuarios.length,
                  itemBuilder: (context, index) {
                    final u = usuarios[index];

                    return Card(
                      child: ListTile(
                        title: Text(u.nombreCompleto),
                        subtitle: Text("Código: ${u.codUsuario}\nEmail: ${u.email}"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => mostrarFormulario(usuario: u),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => confirmarEliminar(u),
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
