import 'package:flutter/material.dart';
import '../api_service.dart';

class ProveedoresPage extends StatefulWidget {
  const ProveedoresPage({super.key});

  @override
  State<ProveedoresPage> createState() => _ProveedoresPageState();
}

class _ProveedoresPageState extends State<ProveedoresPage> {
  final ApiService api = ApiService();
  List<Proveedor> proveedores = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    cargarProveedores();
  }

  Future<void> cargarProveedores() async {
    setState(() => loading = true);
    proveedores = await api.getProveedores();
    setState(() => loading = false);
  }

  // ----------------------------------------------------------
  // ---------- MODAL PARA CREAR / EDITAR ----------
  // ----------------------------------------------------------
  void mostrarFormulario({Proveedor? proveedor}) {
    final TextEditingController nombreCtrl =
        TextEditingController(text: proveedor?.nombre);
    final TextEditingController telCtrl = TextEditingController();
    final TextEditingController dirCtrl = TextEditingController();
    final TextEditingController correoCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title:
              Text(proveedor == null ? "Agregar Proveedor" : "Editar Proveedor"),
          content: SizedBox(
            width: 350,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombreCtrl,
                  decoration: const InputDecoration(labelText: "Nombre"),
                ),
                TextField(
                  controller: telCtrl,
                  decoration: const InputDecoration(labelText: "Teléfono"),
                ),
                TextField(
                  controller: dirCtrl,
                  decoration: const InputDecoration(labelText: "Dirección"),
                ),
                TextField(
                  controller: correoCtrl,
                  decoration: const InputDecoration(labelText: "Correo"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text("Cancelar"),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: Text(proveedor == null ? "Guardar" : "Actualizar"),
              onPressed: () async {
                if (nombreCtrl.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("El nombre es obligatorio"),
                    ),
                  );
                  return;
                }

                bool ok;
                if (proveedor == null) {
                  // Crear
                  ok = await Proveedor(id: 0, nombre: "")
                      .crearProveedor(nombreCtrl.text,
                          telefono: telCtrl.text,
                          direccion: dirCtrl.text,
                          correo: correoCtrl.text);
                } else {
                  // Editar
                  ok = await Proveedor(id: proveedor.id, nombre: "")
                      .actualizarProveedor(proveedor.id, nombreCtrl.text,
                          telefono: telCtrl.text,
                          direccion: dirCtrl.text,
                          correo: correoCtrl.text);
                }

                if (ok) {
                  Navigator.pop(context);
                  cargarProveedores();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(proveedor == null
                            ? "Proveedor creado"
                            : "Proveedor actualizado")),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text("Error al procesar la solicitud")),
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
  // ---------- CONFIRMAR ELIMINACIÓN ----------
  // ----------------------------------------------------------
  void confirmarEliminar(Proveedor proveedor) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Eliminar proveedor"),
        content: Text("¿Eliminar a '${proveedor.nombre}'?"),
        actions: [
          TextButton(
            child: const Text("Cancelar"),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Eliminar"),
            onPressed: () async {
              bool ok =
                  await Proveedor(id: proveedor.id, nombre: "")
                      .eliminarProveedor(proveedor.id);

              Navigator.pop(context);

              if (ok) {
                cargarProveedores();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content:
                          Text("Proveedor '${proveedor.nombre}' eliminado")),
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
  // ------------------ UI PRINCIPAL --------------------------
  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Proveedores"),
        actions: [
          IconButton(
            onPressed: cargarProveedores,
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
          : proveedores.isEmpty
              ? const Center(child: Text("No hay proveedores registrados"))
              : ListView.builder(
                  itemCount: proveedores.length,
                  itemBuilder: (context, index) {
                    final p = proveedores[index];

                    return Card(
                      child: ListTile(
                        title: Text(p.nombre),
                        subtitle: Text("Correo: ${p.id}"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => mostrarFormulario(proveedor: p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => confirmarEliminar(p),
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
