// ignore_for_file: sort_child_properties_last, avoid_print

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tewu_flutter/api_service.dart'; // Importa tu servicio

class InventarioPage extends StatefulWidget {
  const InventarioPage({Key? key}) : super(key: key);

  @override
  _InventarioPageState createState() => _InventarioPageState();
}

class _InventarioPageState extends State<InventarioPage> {
  late Future<List<Producto>> _productosFuture;
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    _cargarProductos();
    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text.toLowerCase();
      });
    });
  }

  void _cargarProductos() {
    setState(() {
      _productosFuture = _apiService.getProductos();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- Diálogo para Eliminar Producto ---
  void _mostrarDialogoEliminar(int id, String nombre) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: Text('¿Estás seguro de que deseas eliminar el producto "$nombre"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              Navigator.of(context).pop(); // Cierra el diálogo
              bool exito = await _apiService.deleteProducto(id);
              if (mounted) {
                if (exito) {
                  _showCustomSnackBar('Producto eliminado exitosamente.', backgroundColor: Colors.green);
                  _cargarProductos(); // Recarga la lista
                } else {
                  _showCustomSnackBar('Error al eliminar el producto.', backgroundColor: Colors.redAccent);
                }
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  // --- Diálogo para Agregar/Editar Producto ---
void _mostrarDialogoProducto(Producto? producto) {
    final bool isEditing = producto != null;
    final _formKey = GlobalKey<FormState>();

    // Controladores (pre-llenar si es edición)
    final _nombreController = TextEditingController(text: producto?.nombre ?? '');
    final _descController = TextEditingController(text: producto?.descripcion ?? '');
    final _precioController = TextEditingController(text: producto?.precio.toString() ?? '');
    final _stockController = TextEditingController(text: producto?.stock.toString() ?? '');
    // --- ¡REMOVIDOS! Controladores de ID de proveedor y categoría ---
    // final _proveedorController = ...
    // final _categoriaController = ...
    final _imagenController = TextEditingController(text: producto?.imagenUrl ?? '');

    bool _isLoading = false;

    // --- ¡NUEVO! ---
    // Variables para guardar la selección de los Dropdowns
    int? _selectedCategoriaId = producto?.idCategoria;
    int? _selectedProveedorId = producto?.idProveedor;

    // --- ¡NUEVO! ---
    // Futures para cargar los datos de los dropdowns
    // Se inicializan aquí para que FutureBuilder no los llame repetidamente
    final Future<List<Categoria>> _categoriasFuture = _apiService.getCategorias();
    final Future<List<Proveedor>> _proveedoresFuture = _apiService.getProveedores();


    showDialog(
      context: context,
      barrierDismissible: !_isLoading, // Previene cerrar mientras guarda
      builder: (context) {
        return StatefulBuilder( // Para el indicador de carga Y los dropdowns
          builder: (context, setDialogState) {
            
            Future<void> _guardarProducto() async {
              if (!_formKey.currentState!.validate()) return; // Validar formulario

              // --- ¡NUEVO! Validación simple para dropdowns ---
              if (_selectedCategoriaId == null) {
                _showCustomSnackBar('Por favor, selecciona una categoría.', backgroundColor: Colors.orangeAccent);
                return; 
              }
              if (_selectedProveedorId == null) {
                _showCustomSnackBar('Por favor, selecciona un proveedor.', backgroundColor: Colors.orangeAccent);
                return;
              }

              if (_isLoading) return; // Prevenir doble envío

              setDialogState(() { _isLoading = true; });

              // Crear objeto Producto desde los controladores Y las variables de estado
              final productoAGuardar = Producto(
                id: producto?.id ?? 0, 
                nombre: _nombreController.text,
                descripcion: _descController.text,
                precio: double.tryParse(_precioController.text) ?? 0.0,
                stock: int.tryParse(_stockController.text) ?? 0,
                // --- ¡MODIFICADO! ---
                idProveedor: _selectedProveedorId, // Usar la variable de estado
                idCategoria: _selectedCategoriaId, // Usar la variable de estado
                imagenUrl: _imagenController.text.isNotEmpty ? _imagenController.text : null,
              );

              bool exito = false;
              if (isEditing) {
                exito = await _apiService.updateProducto(producto.id, productoAGuardar);
              } else {
                exito = await _apiService.addProducto(productoAGuardar);
              }

              if (!mounted) return; // Comprobar contexto

              setDialogState(() { _isLoading = false; });

              if (exito) {
                _showCustomSnackBar(
                  isEditing ? 'Producto actualizado' : 'Producto añadido',
                  backgroundColor: Colors.green
                );
                Navigator.of(context).pop(); // Cerrar diálogo
                _cargarProductos(); // Recargar lista
              } else {
                 _showCustomSnackBar(
                  'Error al guardar el producto',
                  backgroundColor: Colors.redAccent
                );
              }
            }

            return AlertDialog(
              title: Text(isEditing ? 'Editar Producto' : 'Añadir Producto'),
              content: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: _nombreController,
                        decoration: const InputDecoration(labelText: 'Nombre *', border: OutlineInputBorder()),
                        validator: (val) => (val == null || val.isEmpty) ? 'Requerido' : null,
                        enabled: !_isLoading,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descController,
                        decoration: const InputDecoration(labelText: 'Descripción', border: OutlineInputBorder()),
                        enabled: !_isLoading,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _precioController,
                              decoration: const InputDecoration(labelText: 'Precio *', prefixText: '\$', border: OutlineInputBorder()),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                              validator: (val) => (val == null || val.isEmpty || double.tryParse(val) == null) ? 'Inválido' : null,
                              enabled: !_isLoading,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _stockController,
                              decoration: const InputDecoration(labelText: 'Stock *', border: OutlineInputBorder()),
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              validator: (val) => (val == null || val.isEmpty || int.tryParse(val) == null) ? 'Inválido' : null,
                              enabled: !_isLoading,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // --- ¡NUEVO! Dropdown de Categorías ---
                      FutureBuilder<List<Categoria>>(
                        future: _categoriasFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Categoría *',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Cargando categorías...'),
                                  SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)),
                                ],
                              ),
                            );
                          }

                          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                            return InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Categoría *',
                                border: OutlineInputBorder(),
                                errorText: 'Error al cargar',
                              ),
                              child: Text('No se pudieron cargar categorías', style: TextStyle(color: Colors.red[700])),
                            );
                          }

                          final categorias = snapshot.data!;
                          // Validar que el ID seleccionado (en edición) todavía exista
                          final bool isCategoriaValid = _selectedCategoriaId != null && 
                                                        categorias.any((c) => c.id == _selectedCategoriaId);

                          return DropdownButtonFormField<int>(
                            value: isCategoriaValid ? _selectedCategoriaId : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Categoría *',
                              border: OutlineInputBorder(),
                            ),
                            hint: const Text('Selecciona una categoría'),
                            items: categorias.map((Categoria categoria) {
                              return DropdownMenuItem<int>(
                                value: categoria.id,
                                child: Text(categoria.nombre, overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: _isLoading ? null : (int? newValue) { 
                              setDialogState(() {
                                _selectedCategoriaId = newValue;
                              });
                            },
                            validator: (value) => value == null ? 'Requerido' : null,
                          );
                        },
                      ),

                      const SizedBox(height: 12),

                      // --- ¡NUEVO! Dropdown de Proveedores ---
                      FutureBuilder<List<Proveedor>>(
                        future: _proveedoresFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Proveedor *',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Cargando proveedores...'),
                                  SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)),
                                ],
                              ),
                            );
                          }

                          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                            return InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Proveedor *',
                                border: OutlineInputBorder(),
                                errorText: 'Error al cargar',
                              ),
                              child: Text('No se pudieron cargar proveedores', style: TextStyle(color: Colors.red[700])),
                            );
                          }

                          final proveedores = snapshot.data!;
                          final bool isProveedorValid = _selectedProveedorId != null &&
                                                        proveedores.any((p) => p.id == _selectedProveedorId);

                          return DropdownButtonFormField<int>(
                            value: isProveedorValid ? _selectedProveedorId : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Proveedor *',
                              border: OutlineInputBorder(),
                            ),
                            hint: const Text('Selecciona un proveedor'),
                            items: proveedores.map((Proveedor proveedor) {
                              return DropdownMenuItem<int>(
                                value: proveedor.id,
                                child: Text(proveedor.nombre, overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: _isLoading ? null : (int? newValue) {
                              setDialogState(() {
                                _selectedProveedorId = newValue;
                              });
                            },
                            validator: (value) => value == null ? 'Requerido' : null,
                          );
                        },
                      ),
                       
                       const SizedBox(height: 12),
                      TextFormField(
                        controller: _imagenController,
                        decoration: const InputDecoration(labelText: 'URL de Imagen (Opcional)', border: OutlineInputBorder()),
                        enabled: !_isLoading,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: _isLoading ? null : _guardarProducto,
                  child: _isLoading 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- Widget para la imagen del producto (reutilizado de ventas_page) ---
  Widget _buildProductImage(String? imageUrl, String productName) {
  // Si no tiene URL, mostrar ícono
  if (imageUrl == null || imageUrl.isEmpty) {
    return const Center(
      child: Icon(Icons.inventory_2_outlined, size: 28, color: Colors.grey),
    );
  }

  // URL completa usando baseUrl
  final String fullImageUrl = "${ApiService.imageBaseUrl}$imageUrl";

  return Image.network(
    fullImageUrl,
    fit: BoxFit.cover,
    loadingBuilder: (context, child, loadingProgress) {
      if (loadingProgress == null) return child;
      return const Center(
        child: CircularProgressIndicator(strokeWidth: 2.0),
      );
    },

    // ❗❗ Cuando falle la carga → icono inventory_2_outlined
    errorBuilder: (context, error, stackTrace) {
      print("Error cargando imagen '$imageUrl' para '$productName': $error");
      return const Center(
        child: Icon(Icons.inventory_2_outlined, size: 28, color: Colors.grey),
      );
    },
  );
}

  // --- SnackBar Personalizado (reutilizado) ---
  void _showCustomSnackBar(String message, {Color? backgroundColor}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); 
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
        backgroundColor: backgroundColor ?? Colors.black87.withOpacity(0.8), 
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        margin: const EdgeInsets.symmetric(vertical: 30, horizontal: 200), 
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        duration: const Duration(seconds: 2),
        elevation: 6.0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100], // Fondo ligeramente gris
      // --- AppBar con Título y Barra de Búsqueda ---
      appBar: AppBar(
        title: const Text('Gestión de Inventario'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o categoría...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                suffixIcon: _searchText.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _cargarProductos(); // Lógica de recarga
        },
        child: FutureBuilder<List<Producto>>(
          future: _productosFuture,
          builder: (context, snapshot) {
            // --- Estado de Carga ---
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            // --- Estado de Error ---
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 60),
                      const SizedBox(height: 16),
                      Text('Error al cargar inventario', style: Theme.of(context).textTheme.headlineSmall),
                      Text('${snapshot.error}', textAlign: TextAlign.center),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                        onPressed: _cargarProductos,
                      )
                    ],
                  ),
                ),
              );
            }
            // --- Estado Sin Datos ---
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('No hay productos en el inventario.'),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Añadir primer producto'),
                      onPressed: () => _mostrarDialogoProducto(null),
                    )
                  ],
                ),
              );
            }

            // --- Estado con Datos (Mostrar Lista) ---
            final todosLosProductos = snapshot.data!;
            // Filtrar productos basado en el texto de búsqueda
            final productosFiltrados = todosLosProductos.where((producto) {
              final nombre = producto.nombre.toLowerCase();
              final categoria = producto.nombreCategoria?.toLowerCase() ?? '';
              return nombre.contains(_searchText) || categoria.contains(_searchText);
            }).toList();

            if (productosFiltrados.isEmpty && _searchText.isNotEmpty) {
               return Center(
                 child: Text('No se encontraron productos para "$_searchText"'),
               );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: productosFiltrados.length,
              itemBuilder: (context, index) {
                final producto = productosFiltrados[index];
                return Card(
                  elevation: 2.0,
                  margin: const EdgeInsets.symmetric(vertical: 6.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                  child: ListTile(
                    leading: Container(
                      width: 50,
                      height: 50,
                      clipBehavior: Clip.antiAlias, // Recortar imagen
                      decoration: BoxDecoration(
                         borderRadius: BorderRadius.circular(8.0),
                         color: Colors.grey[200],
                      ),
                      child: _buildProductImage(producto.imagenUrl, producto.nombre),
                    ),
                    title: Text(producto.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      'Stock: ${producto.stock}  |  Precio: \$${producto.precio.toStringAsFixed(2)}\nCat: ${producto.nombreCategoria ?? 'N/A'}  |  Prov: ${producto.nombreProveedor ?? 'N/A'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit_outlined, color: Colors.blue[700]),
                          tooltip: 'Editar',
                          onPressed: () => _mostrarDialogoProducto(producto),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline, color: Colors.red[700]),
                          tooltip: 'Eliminar',
                          onPressed: () => _mostrarDialogoEliminar(producto.id, producto.nombre),
                        ),
                      ],
                    ),
                    onTap: () => _mostrarDialogoProducto(producto), // Editar al tocar
                  ),
                );
              },
            );
          },
        ),
      ),
      // --- Botón Flotante para Añadir ---
      floatingActionButton: FloatingActionButton(
        onPressed: () => _mostrarDialogoProducto(null),
        tooltip: 'Añadir Producto',
        child: const Icon(Icons.add),
        backgroundColor: Colors.cyan,
      ),
    );
  }
}
