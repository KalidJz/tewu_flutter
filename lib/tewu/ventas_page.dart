import 'package:flutter/material.dart';
// Asegúrate que la ruta sea correcta según tu estructura
import 'package:tewu_flutter/api_service.dart';
import 'dart:async'; // Para manejo de Future
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert'; // Para jsonEncode/jsonDecode
import 'package:flutter/services.dart'; // Para filtrar entrada de números


// --- Clase para representar un item en el carrito ---
class CartItem {
  final Producto producto;
  double cantidad; // Cantidad puede ser decimal

  CartItem({required this.producto, this.cantidad = 1.0});

  double get subtotal => producto.precio * cantidad;
}

class VentasPage extends StatefulWidget {
  const VentasPage({Key? key}) : super(key: key);

  @override
  _VentasPageState createState() => _VentasPageState();
}

class _VentasPageState extends State<VentasPage> with TickerProviderStateMixin {
  late TabController _productTabController;
  late TabController _saleTabController;

  // Estado para guardar los productos
  late Future<List<Producto>> _productosFuture;
  final ApiService _apiService = ApiService();

  // Set para guardar los IDs de productos favoritos
  final Set<int> _favoriteProductIds = {};

  // Estado para guardar los carritos de cada pestaña de venta
  final Map<int, List<CartItem>> _salesCarts = {
    0: [],
    1: [],
    2: [],
  };

  // Estado para indicar si se está procesando una venta
  bool _isProcessingSale = false;

  // --- 🔎 NUEVO: Controladores para la búsqueda ---
  final TextEditingController _searchController = TextEditingController();
  String _searchText = '';


  // --- 🔹 FUNCIONES PARA GUARDAR/CARGAR 🔹 ---

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setStringList('favoritos', _favoriteProductIds.map((e) => e.toString()).toList());
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final favList = prefs.getStringList('favoritos') ?? [];
    setState(() {
      _favoriteProductIds.addAll(favList.map(int.parse));
    });
  }

  Future<void> _saveCarts() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> cartsJson = {};

    _salesCarts.forEach((index, items) {
      cartsJson[index.toString()] = items.map((item) => {
            'id': item.producto.id,
            'nombre': item.producto.nombre,
            'precio': item.producto.precio,
            'imagen': item.producto.imagenUrl,
            'stock': item.producto.stock,
            'cantidad': item.cantidad,
          }).toList();
    });

    prefs.setString('carts', jsonEncode(cartsJson));
  }

  Future<void> _loadCarts() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('carts');
    if (data == null) return;

    final Map<String, dynamic> decoded = jsonDecode(data);
    final Map<int, List<CartItem>> loadedCarts = {};
    
    List<Producto> productosApi = [];
    try {
      productosApi = await _apiService.getProductos();
    } catch (e) {
      print("Error al cargar productos de API durante _loadCarts: $e");
    }

    decoded.forEach((key, list) {
      loadedCarts[int.parse(key)] = (list as List).map((item) {
        
        Producto productoCompleto;
        try {
           productoCompleto = productosApi.firstWhere((p) => p.id == item['id']);
        } catch (e) {
           productoCompleto = Producto(
            id: item['id'],
            nombre: item['nombre'] ?? 'Producto no encontrado',
            precio: (item['precio'] as num?)?.toDouble() ?? 0.0,
            imagenUrl: item['imagen'],
            stock: (item['stock'] as num?)?.toInt() ?? 0,
            descripcion: null, 
            idProveedor: null,
            idCategoria: null,
          );
        }

        return CartItem(
          producto: productoCompleto,
          cantidad: (item['cantidad'] as num?)?.toDouble() ?? 1.0,
        );
      }).toList();
    });

    setState(() {
      _salesCarts.clear();
      _salesCarts.addAll(loadedCarts);
    });
  }

  @override
  void initState() {
    super.initState();
    _productTabController = TabController(length: 3, vsync: this);
    _saleTabController = TabController(length: 3, vsync: this);
    _saleTabController.addListener(() { setState(() {}); });
    
    _cargarProductos();

    // Cargar favoritos y carritos almacenados
    _loadFavorites();
    _loadCarts();

    // --- 🔎 NUEVO: Listener para la búsqueda ---
    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text.toLowerCase();
      });
    });
  }

  // --- Lógica de Carga de Datos ---
  void _cargarProductos() {
    setState(() {
      _productosFuture = _apiService.getProductos();
    });
  }

  // --- ¡NUEVO! Función para mostrar SnackBar personalizado ---
  void _showCustomSnackBar(String message, {Color? backgroundColor}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); 
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
        backgroundColor: backgroundColor ?? Colors.black87.withOpacity(0.8), 
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        margin: const EdgeInsets.symmetric(vertical: 30, horizontal: 200), 
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        duration: const Duration(seconds: 2),
        elevation: 6.0,
      ),
    );
  }

  // --- Lógica de Carrito y Favoritos (con guardado) ---

  void _toggleFavorite(int productId) {
    setState(() {
      if (_favoriteProductIds.contains(productId)) {
        _favoriteProductIds.remove(productId);
      } else {
        _favoriteProductIds.add(productId);
      }
    });
    _saveFavorites(); // ✅ Guardar
  }

  void _addProductToCart(Producto producto) {
    final int currentSaleIndex = _saleTabController.index;
      if (!_salesCarts.containsKey(currentSaleIndex)) {
        _salesCarts[currentSaleIndex] = [];
      }
    final List<CartItem> currentCart = _salesCarts[currentSaleIndex]!;

    setState(() {
      int existingIndex = currentCart.indexWhere((item) => item.producto.id == producto.id);

      if (existingIndex != -1) {
        currentCart[existingIndex].cantidad += 1.0;
      } else {
        currentCart.add(CartItem(producto: producto, cantidad: 1.0));
      }
    });
    _saveCarts(); // ✅ Guardar
    _showCustomSnackBar('Añadido: ${producto.nombre}'); // Muestra notificación
  }

  void _updateCartItemQuantity(int saleIndex, int itemIndex, double change) {
    if (_salesCarts.containsKey(saleIndex) && itemIndex >= 0 && itemIndex < _salesCarts[saleIndex]!.length) {
      final List<CartItem> currentCart = _salesCarts[saleIndex]!;
      setState(() {
        double nuevaCantidad = currentCart[itemIndex].cantidad + change;
        if (nuevaCantidad > 0) {
          currentCart[itemIndex].cantidad = nuevaCantidad;
        } else {
          currentCart.removeAt(itemIndex);
        }
      });
      _saveCarts(); // ✅ Guardar
    }
  }


  void _removeCartItem(int saleIndex, int itemIndex) {
    if (_salesCarts.containsKey(saleIndex) && itemIndex >= 0 && itemIndex < _salesCarts[saleIndex]!.length) {
      final List<CartItem> currentCart = _salesCarts[saleIndex]!;
      setState(() {
        currentCart.removeAt(itemIndex);
      });
      _saveCarts(); // ✅ Guardar
    }
  }

  void _clearCurrentCart() {
    final int currentSaleIndex = _saleTabController.index;
    setState(() {
      _salesCarts[currentSaleIndex] = [];
    });
    _saveCarts(); // ✅ Guardar
  }

  // --- Lógica de Cálculo ---

  double _calculateTotal(int saleIndex) {
    double total = 0;
    if (_salesCarts.containsKey(saleIndex)) {
      for (var item in _salesCarts[saleIndex]!) {
        total += item.subtotal;
      }
    }
    return total;
  }

  double _calculateTotalItems(int saleIndex) {
    double totalItems = 0.0;
      if (_salesCarts.containsKey(saleIndex)) {
        totalItems = _salesCarts[saleIndex]!.fold(0.0, (sum, item) => sum + item.cantidad);
      }
    return totalItems;
  }
  
  // --- Lógica de COBRO ---

  Future<bool> _processCheckout() async {
    final int currentSaleIndex = _saleTabController.index;
    final List<CartItem> currentCart = _salesCarts[currentSaleIndex] ?? [];
    final double currentTotal = _calculateTotal(currentSaleIndex);

    if (currentCart.isEmpty) {
      _showCustomSnackBar('El carrito está vacío.', backgroundColor: Colors.orangeAccent);
      return false;
    }

    setState(() { _isProcessingSale = true; });

    try {
      const int idUsuarioActual = 1;
      final List<DetalleVenta> detallesParaApi = currentCart.map((item) =>
        DetalleVenta(
          id_producto: item.producto.id,
          cantidad: item.cantidad
        )
      ).toList();

      final resultado = await _apiService.crearCompra(
        idUsuario: idUsuarioActual,
        totalPedido: currentTotal,
        detalles: detallesParaApi,
      );

      if (!mounted) return false;

      if (resultado['success'] == true) {
        return true; // Éxito
      } else {
        _showCustomSnackBar('Error API: ${resultado['data']?['message'] ?? 'Error desconocido'}', backgroundColor: Colors.redAccent);
        return false;
      }
    } catch (e) {
      _showCustomSnackBar('Error inesperado: ${e.toString()}', backgroundColor: Colors.redAccent);
      print("Error procesando checkout: $e");
      return false;
    } finally {
      if (mounted) {
        setState(() { _isProcessingSale = false; });
      }
    }
  }

  // --- Diálogo de PAGO ---
  void _showPaymentDialog(int saleIndex, double currentTotal) {
    final TextEditingController pagaConController = TextEditingController();
    double cambio = 0.0;
    bool puedeCobrar = false;
    bool _isConfirmingPayment = false; // Estado de carga local del diálogo

    if ((_salesCarts[saleIndex] ?? []).isEmpty) {
      _showCustomSnackBar('El carrito está vacío.', backgroundColor: Colors.orangeAccent);
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: !_isConfirmingPayment,
      builder: (contextDialogCobro) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            
            void calcularCambio(String value) {
              double? pagaCon = double.tryParse(value);
              if (pagaCon != null && pagaCon >= currentTotal) {
                setDialogState(() {
                  cambio = pagaCon - currentTotal;
                  puedeCobrar = true;
                });
              } else {
                setDialogState(() {
                  cambio = 0.0;
                  puedeCobrar = false;
                });
              }
            }

            Future<void> onConfirmPayment() async {
              if (_isConfirmingPayment) return;
              
              setDialogState(() { _isConfirmingPayment = true; });
              setState(() { _isProcessingSale = true; }); // Bloquear página principal

              bool exitoVenta = await _processCheckout();

              if (!mounted) return;
              Navigator.pop(contextDialogCobro); // Cerrar diálogo

              if (exitoVenta) {
                await _showInvoiceDialog(currentTotal); // Preguntar por factura
                _clearCurrentCart(); // Limpiar carrito
                _cargarProductos(); // Recargar productos
              }
              // El error ya se mostró en _processCheckout
              setState(() { _isProcessingSale = false; }); // Desbloquear página
            }

            return AlertDialog(
              title: const Text('Registrar Pago'),
              contentPadding: const EdgeInsets.all(20.0),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ChoiceChip(
                          label: const Text('Efectivo'),
                          selected: true,
                          onSelected: (val) {},
                          selectedColor: Colors.cyan[100],
                          labelStyle: TextStyle(color: Colors.cyan[900], fontWeight: FontWeight.bold),
                          avatar: Icon(Icons.money_outlined, color: Colors.cyan[900]),
                        ),
                        const SizedBox(width: 10),
                        ChoiceChip(
                          label: Text('Tarjeta', style: TextStyle(color: Colors.grey[500])),
                          selected: false,
                          onSelected: null,
                          avatar: Icon(Icons.credit_card_off_outlined, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                    const Divider(height: 24, thickness: 1),
                    Text('TOTAL A PAGAR:', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),),
                    Text('\$${currentTotal.toStringAsFixed(2)}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.cyan),),
                    const SizedBox(height: 20),
                    TextField( // Usará el tema global de main.dart
                      controller: pagaConController,
                      onChanged: calcularCambio,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                       inputFormatters: [ FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')), ],
                      decoration: const InputDecoration(
                        labelText: 'Paga con',
                        prefixText: '\$ ',
                        // El estilo (bordes, etc.) vendrá del tema global
                      ),
                      enabled: !_isConfirmingPayment,
                    ),
                    const SizedBox(height: 16),
                    Text('CAMBIO:', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),),
                    Text(
                      '\$${cambio.toStringAsFixed(2)}',
                       style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                         fontWeight: FontWeight.bold, 
                         color: (puedeCobrar) ? Colors.black87 : Colors.grey
                        ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isConfirmingPayment ? null : () => Navigator.pop(contextDialogCobro),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton.icon(
                  onPressed: (puedeCobrar && !_isConfirmingPayment) ? onConfirmPayment : null,
                  icon: _isConfirmingPayment
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check_circle_outline),
                  label: Text(_isConfirmingPayment ? 'PROCESANDO...' : 'Confirmar Venta'),
                   style: ElevatedButton.styleFrom( backgroundColor: Colors.green, foregroundColor: Colors.white,),
                ),
              ],
            );
          },
        );
      },
    );
  }


  // --- Diálogo de FACTURA ---
  Future<void> _showInvoiceDialog(double totalVenta) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (contextDialogFactura) => AlertDialog(
        title: const Text('¿Desea factura?'),
        content: const Text('La venta se ha registrado. ¿Desea recibir una factura por correo?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(contextDialogFactura);
              _showCustomSnackBar('¡Venta registrada exitosamente!', backgroundColor: Colors.green);
            },
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(contextDialogFactura);
              _showEmailDialog(totalVenta);
            },
            child: const Text('Sí, enviar factura'),
          ),
        ],
      ),
    );
  }

  // --- Diálogo de CORREO ---
  Future<void> _showEmailDialog(double totalVenta) async {
    final _formKey = GlobalKey<FormState>();
    final _nombreController = TextEditingController();
    final _correoController = TextEditingController();
    bool _isSending = false;

    await showDialog(
      context: context,
      barrierDismissible: !_isSending,
      builder: (contextDialogCorreo) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            
            Future<void> _enviar() async {
              if (!_formKey.currentState!.validate()) return;
              setDialogState(() { _isSending = true; });

              final resultado = await _apiService.enviarFactura(
                nombre: _nombreController.text, 
                correo: _correoController.text, 
                total: totalVenta
              );

              if (!Navigator.of(contextDialogCorreo).mounted) return; 

              if (resultado['success'] == true) {
                _showCustomSnackBar(resultado['data']?['message'] ?? 'Factura enviada.', backgroundColor: Colors.green);
                Navigator.pop(contextDialogCorreo);
              } else {
                _showCustomSnackBar('Error: ${resultado['data']?['message'] ?? 'No se pudo enviar'}', backgroundColor: Colors.redAccent);
                setDialogState(() { _isSending = false; });
              }
            }

            return AlertDialog(
              title: const Text('Enviar Factura'),
              content: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _nombreController,
                      decoration: const InputDecoration(labelText: 'Nombre del Cliente *'),
                      validator: (value) => (value == null || value.isEmpty) ? 'Campo requerido' : null,
                      enabled: !_isSending,
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _correoController,
                      decoration: const InputDecoration(labelText: 'Correo Electrónico *'),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Campo requerido';
                        final emailRegex = RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+");
                        if (!emailRegex.hasMatch(value)) return 'Correo inválido';
                        return null;
                      },
                      enabled: !_isSending,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isSending ? null : () => Navigator.pop(contextDialogCorreo),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: _isSending ? null : _enviar,
                  child: _isSending
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Enviar'),
                ),
              ],
            );
          },
        );
      },
    );
  }


  @override
  void dispose() {
    _productTabController.dispose();
    _saleTabController.dispose();
    _searchController.dispose(); // 🔎 Limpiar controlador
    super.dispose();
  }

  // --- WIDGET BUILD ---
  @override
  Widget build(BuildContext context) {
    const Color colorAcentoSolic = Colors.cyan;

    return Row(
      children: [
        // --- PANEL IZQUIERDO ---
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildSearchBar(), // 🔎 Barra de búsqueda
              TabBar(
                controller: _productTabController,
                labelColor: colorAcentoSolic,
                unselectedLabelColor: Colors.grey,
                indicatorColor: colorAcentoSolic,
                tabs: const [
                  Tab(text: 'Todos'),
                  Tab(text: 'Favoritos'),
                  //Tab(text: 'Venta Rápida'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _productTabController,
                  children: [
                    _buildProductGrid('Todos'),
                    _buildProductGrid('Favoritos'),
                    //const Center(child: Text('Venta Rápida (aún no implementado)')),
                  ],
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1, color: Color(0xFFEEEEEE)),
        
        // --- PANEL DERECHO (TICKET) ---
        Expanded(
          flex: 1,
          child: Container( // <-- Contenedor blanco con sombra
            color: Colors.white,
            child: Column(
              children: [
                Container(
                  color: colorAcentoSolic,
                  child: TabBar(
                    controller: _saleTabController,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    indicatorColor: Colors.white,
                    tabs: const [
                      Tab(text: 'VENTA 1'),
                      Tab(text: 'VENTA 2'),
                      Tab(text: 'VENTA 3'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _saleTabController,
                    children: List.generate(3, (index) {
                      // --- CORRECCIÓN: Usar el índice del bucle ('index') como saleIndex ---
                      return _buildSaleTicket('VENTA ${index + 1}', colorAcentoSolic, index);
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- WIDGETS AUXILIARES ---

  Widget _buildSearchBar() {
    return Padding(
      // Añade padding alrededor de la barra
      padding: const EdgeInsets.all(12.0),
      child: TextField(
        controller: _searchController, // 🔎 Conectar controlador
        decoration: InputDecoration(
          hintText: 'Buscar producto por nombre o código...',
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(25.0)),
            borderSide: BorderSide.none, // Sin borde
          ),
          filled: true, // Relleno activado
          fillColor: Colors.white, // Color de relleno blanco
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 20),
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon: _searchText.isNotEmpty // 🔎 Botón para borrar
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                  },
                )
              : null,
          // Estilo se define globalmente en main.dart
        ),
      ),
    );
  }

  Widget _buildProductGrid(String category) {
    return FutureBuilder<List<Producto>>(
      future: _productosFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
           return Center( // Widget de Error
             child: Padding(
               padding: const EdgeInsets.all(16.0),
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   const Icon(Icons.cloud_off, color: Colors.redAccent, size: 50),
                   const SizedBox(height: 10),
                   const Text('Error al cargar productos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center,),
                   const SizedBox(height: 8),
                   Text('Detalle: ${snapshot.error}', style: TextStyle(color: Colors.grey[600]), textAlign: TextAlign.center,),
                   const SizedBox(height: 20),
                   ElevatedButton.icon(
                     icon: const Icon(Icons.refresh),
                     label: const Text('Reintentar'),
                     onPressed: _cargarProductos,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.cyan, foregroundColor: Colors.white),
                   )
                 ],
               ),
             ),
           );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
           return Center( // Widget Sin Productos
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Icon(Icons.inventory_2_outlined, color: Colors.grey[400], size: 50),
                   const SizedBox(height: 10),
                   const Text('No hay productos disponibles', style: TextStyle(fontSize: 16, color: Colors.grey),),
                   const SizedBox(height: 20),
                   ElevatedButton.icon(
                     icon: const Icon(Icons.refresh),
                     label: const Text('Recargar'),
                     onPressed: _cargarProductos,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.cyan[100], foregroundColor: Colors.cyan[800]),
                   )
                 ],
              )
           );
        } else {
          final todosLosProductos = snapshot.data!;

          // 🔎 Filtrar productos basado en el texto de búsqueda
          List<Producto> productosFiltrados = todosLosProductos;
          if (_searchText.isNotEmpty) {
            productosFiltrados = todosLosProductos.where((producto) {
              final nombre = producto.nombre.toLowerCase();
              // Puedes añadir más campos para filtrar aquí (ej. código, categoría)
              return nombre.contains(_searchText);
            }).toList();
          }

          // Filtrado de favoritos (aplicado DESPUÉS de la búsqueda)
          if (category == 'Favoritos') {
            productosFiltrados = productosFiltrados.where((p) => _favoriteProductIds.contains(p.id)).toList();
          }
          
          // Si no hay resultados tras filtrar
          if (productosFiltrados.isEmpty) {
              if (_searchText.isNotEmpty) {
                 return Center(child: Text('No se encontraron productos para "$_searchText"'));
              }
              if (category == 'Favoritos') {
                  return Center( // Widget Sin Favoritos
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.favorite_border, color: Colors.grey[400], size: 50),
                        const SizedBox(height: 10),
                        const Text(
                          'Aún no tienes productos favoritos',
                           style: TextStyle(fontSize: 16, color: Colors.grey),
                         ),
                      ],
                    ),
                  );
              }
          }


          return GridView.builder(
            padding: const EdgeInsets.all(16.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 16.0,
              mainAxisSpacing: 16.0,
              childAspectRatio: 0.65, // Ajusta esto para el tamaño de tarjeta
            ),
            itemCount: productosFiltrados.length, // Usar la lista filtrada
            itemBuilder: (context, index) {
              final producto = productosFiltrados[index]; // Usar la lista filtrada
              final bool isFavorite = _favoriteProductIds.contains(producto.id);

              return Card(
                // La forma redondeada viene del CardTheme en main.dart
                elevation: 2.0, // Elevación más sutil
                clipBehavior: Clip.antiAlias, // Importante para redondear la imagen
                child: Stack(
                  children: [
                    InkWell(
                      onTap: () {
                        _addProductToCart(producto);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Container(
                               color: Colors.grey[100],
                               padding: const EdgeInsets.all(8.0), // Padding para la imagen
                               child: _buildProductImage(producto.imagenUrl, producto.nombre),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Padding(
                              padding: const EdgeInsets.all(10.0), // Más padding
                              child: Column(
                                 mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    producto.nombre,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                    textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                                  ),
                                   const SizedBox(height: 4),
                                  Text(
                                    '\$${producto.precio.toStringAsFixed(2)}',
                                    style: TextStyle(color: Colors.green[700], fontSize: 14, fontWeight: FontWeight.w600),
                                  ),
                                ],
                               ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned( // Botón Favorito
                      top: 4,
                      left: 4,
                      child: IconButton(
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite ? Colors.redAccent : Colors.grey[400],
                        ),
                        iconSize: 24,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: isFavorite ? 'Quitar de favoritos' : 'Añadir a favoritos',
                        onPressed: () => _toggleFavorite(producto.id),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }
      },
    );
  }

  // --- Widget para mostrar imagen (MODIFICADO) ---
  Widget _buildProductImage(String? imageUrl, String productName) {
    // 1. Si la URL es nula o vacía, muestra un icono placeholder
    if (imageUrl == null || imageUrl.isEmpty) {
      return const Center(
        child: Icon(
          Icons.inventory_2_outlined, // Icono de inventario
          size: 40,
          color: Colors.grey,
        ),
      );
    }
  
    // 2. Si la URL SÍ existe, intenta cargarla
    return _loadImageWithNetwork(imageUrl, productName);
  }


   Widget _loadImageWithNetwork(String urlToLoad, String productName) {
     final bool isFullUrl = urlToLoad.startsWith("http://") || urlToLoad.startsWith("https://");

     final String finalUrl = isFullUrl
     ? urlToLoad
     : "${ApiService.imageBaseUrl}$urlToLoad";

     bool isValidUrl = Uri.tryParse(finalUrl)?.hasAbsolutePath ?? false;
     if (!isValidUrl) {
       // Si la URL es inválida, muestra el icono
       return _buildProductImage(null, productName); 
     }

     return Image.network(
       finalUrl,
       fit: BoxFit.contain,
       loadingBuilder: (context, child, loadingProgress) {
         if (loadingProgress == null) return child;
         return Center(
          child: CircularProgressIndicator(
            value: loadingProgress.expectedTotalBytes != null
                ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                : null,
             strokeWidth: 2.0,
          ),
        );
       },
       errorBuilder: (context, error, stackTrace) {
          print("Error en Image.network cargando '$urlToLoad' para '$productName': $error");
         // Si la carga de la URL falla (CORS, 404, etc.), muestra el icono
         return _buildProductImage(null, productName);
       },
     );
   }

// --- Widget del Ticket de Venta (MODIFICADO) ---
Widget _buildSaleTicket(String saleTitle, Color accentColor, int saleIndex) {
  final List<CartItem> currentCart = _salesCarts[saleIndex] ?? [];
  final double currentTotal = _calculateTotal(saleIndex);
  final double totalItems = _calculateTotalItems(saleIndex);

  return Container(
    color: Colors.white, // El fondo ya es blanco por el contenedor padre
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // --- Lista de productos ---
        Expanded(
          child: currentCart.isEmpty
              ? Center(
                  child: Text(
                    'Añade productos al ticket.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[500], fontSize: 16),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(10.0),
                  itemCount: currentCart.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: Colors.grey[200]),
                  itemBuilder: (context, index) {
                    final item = currentCart[index];
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 22, // <-- Más grande
                        backgroundColor: Colors.grey[100],
                        child: ClipOval( // Asegurar que la imagen sea redonda
                          child: _buildProductImage(
                              item.producto.imagenUrl, item.producto.nombre),
                        ),
                      ),
                      
                      // --- ¡CAMBIO AQUÍ! ---
                      // Se usa un Column en el 'title' para evitar el overflow
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.producto.nombre,
                            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
                            maxLines: 2, // Permite hasta 2 líneas
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                           'Precio: \$${item.producto.precio.toStringAsFixed(2)}',
                           style: TextStyle(color: Colors.grey[600], fontSize: 13),
                          ),
                        ],
                      ),
                      // --- FIN DEL CAMBIO ---
                      
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline,
                                color: Colors.redAccent),
                            iconSize: 22,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () =>
                                _updateCartItemQuantity(saleIndex, index, -1.0),
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 2.0),
                            child: Text(
                              item.cantidad == item.cantidad.truncateToDouble()
                                  ? item.cantidad.toStringAsFixed(0)
                                  : item.cantidad.toStringAsFixed(1),
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline,
                                color: Colors.green),
                            iconSize: 22,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () =>
                                _updateCartItemQuantity(saleIndex, index, 1.0),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.black54),
                            iconSize: 22,
                            padding: const EdgeInsets.only(left: 8.0),
                            constraints: const BoxConstraints(),
                            onPressed: () => _removeCartItem(saleIndex, index),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        
        // --- Divisor y Totales ---
        const Divider(height: 1, thickness: 1, color: Color.fromARGB(255, 255, 255, 255)),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Productos:',
                      style: TextStyle(fontSize: 16, color: Colors.grey[700])),
                  Text(
                    totalItems == totalItems.truncateToDouble()
                        ? totalItems.toStringAsFixed(0)
                        : totalItems.toStringAsFixed(1),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total:',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text('\$${currentTotal.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold, color: accentColor)),
                ],
              ),
            ],
          ),
        ),
        
        // --- Botones de Acción (REDISÑADOS) ---
        Container(
          padding: const EdgeInsets.all(6.0),
          color: const Color.fromARGB(255, 255, 255, 255), // Fondo sutil para la barra de botones
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Botones pequeños rediseñados
              _buildActionButton(
                context,
                icon: Icons.calculate_outlined,
                label: 'Cobro Exacto',
                onTap: _isProcessingSale ? null : () async {
                  bool exito = await _processCheckout();
                  if (mounted && exito) {
                    await _showInvoiceDialog(currentTotal);
                    _clearCurrentCart();
                    _cargarProductos();
                  }
                },
              ),
              _buildActionButton(
                context,
                icon: Icons.qr_code_scanner, 
                label: 'Escanear', 
                onTap: () {
                   _showCustomSnackBar('Acción: Escanear (lógica pendiente)');
                }
              ),
              _buildActionButton(
                context,
                icon: Icons.delete_sweep_outlined,
                label: 'Limpiar',
                onTap: _isProcessingSale ? null : _clearCurrentCart,
              ),

              const SizedBox(width: 2), // Separador


              // Botón "COBRAR"
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isProcessingSale
                      ? null
                      : () => _showPaymentDialog(saleIndex, currentTotal), // <-- Aquí estaba el error, usar saleIndex
                  icon: const Icon(Icons.payment, color: Colors.white),
                      
                  label: Text(
                    _isProcessingSale ? 'PROCESANDO...' : 'COBRAR',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isProcessingSale ? Colors.grey : Colors.cyan, // Color principal
                    padding: const EdgeInsets.symmetric(vertical: 16), // Botón más alto
                    // La forma redondeada viene del tema global
                  ),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

// --- Widget de Botón de Acción (REDISÑADO) ---
Widget _buildActionButton(BuildContext context, {
    required IconData icon, 
    required String label, 
    required VoidCallback? onTap
  }) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8.0),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      decoration: BoxDecoration(
        color: onTap == null ? Colors.grey[200] : const Color.fromARGB(255, 255, 255, 255),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: onTap == null ? Colors.grey[500] : Colors.black87, size: 26),
          const SizedBox(height: 6),
          Text(
            label, 
            style: TextStyle(
              fontSize: 11, 
              color: onTap == null ? Colors.grey[500] : Colors.black87,
              fontWeight: FontWeight.w600
            )
          ),
        ],
      ),
    ),
  );
}

} // Fin de _VentasPageState