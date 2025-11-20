// ignore_for_file: avoid_print

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // Para kDebugMode
import 'dart:convert'; // Para convertir a JSON

  // --- ¡CONFIGURACIÓN IMPORTANTE DE URL! ---
  // Descomenta la línea que necesitas
  
  // Opción 1: Para FLUTTER WEB
  const String baseDomain = 'http://localhost:3000';
  
  // Opción 2: Para EMULADOR ANDROID
  // static const String baseDomain = 'http://10.0.2.2:3000';
  
  // --- URLs construidas dinámicamente ---
  const String _apiBaseUrl = '$baseDomain/api'; // Para llamadas a la API
  const String baseStaticUrl = baseDomain; // Para imágenes (si usas /public)

// --- Modelo Usuario ---
class Usuario {
  final int id;
  final String codUsuario; // Nota: En tu BD es INT, aquí lo tratamos como String
  final String nombreCompleto;
  final String email;
  final String ? contrasena; // Añadido para manejo interno (no desde API)
  final int? idRol; // Tu BD permite NULL

  Usuario({
    required this.id,
    required this.codUsuario,
    required this.nombreCompleto,
    required this.email,
    this.contrasena,
    this.idRol, // Acepta nulo
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id_usuario'],
      codUsuario: json['cod_usuario']?.toString() ?? '', // Convertir a String
      nombreCompleto: json['nombre_completo'] ?? '',
      email: json['email'] ?? '',
      idRol: json['id_rol'], // Puede ser nulo
    );
  }
}

// --- Modelo Producto ---
class Producto {
  final int id;
  final String nombre;
  final String? descripcion; // Hecho opcional para seguridad
  final double precio;
  final int stock;
  final int? idProveedor; // Hecho opcional para seguridad
  final int? idCategoria; // Hecho opcional para seguridad
  final String? imagenUrl;
  // --- CAMPOS AÑADIDOS (del JOIN en la API) ---
  final String? nombreCategoria;
  final String? nombreProveedor;

  Producto({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.precio,
    required this.stock,
    this.idProveedor, // Opcional
    this.idCategoria, // Opcional
    this.imagenUrl,
    // --- AÑADIDOS AL CONSTRUCTOR ---
    this.nombreCategoria,
    this.nombreProveedor,
  });

  // Fábrica para crear un Producto desde JSON (ACTUALIZADA)
  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: json['id_producto'],
      nombre: json['nombre_producto'] ?? 'Sin Nombre',
      descripcion: json['descripcion_producto'], // Puede ser nulo
      precio: (json['precio_producto'] as num?)?.toDouble() ?? 0.0,
      stock: json['cantidad_producto'] ?? 0,
      idProveedor: json['id_proveedor'], // Puede ser nulo
      idCategoria: json['id_categoria'], // Puede ser nulo
      imagenUrl: json['imagen_url'], // Puede ser nulo
      // --- CAMPOS NUEVOS LEÍDOS DEL JSON ---
      nombreCategoria: json['nombre_categoria'], // Viene del JOIN
      nombreProveedor: json['nombre_proveedor'], // Viene del JOIN
    );
  }

  // --- MÉTODO NUEVO: Para enviar a la API ---
  Map<String, dynamic> toJson() {
    return {
      // Mapea los nombres de la clase a los nombres de la BD/API
      'nombre_producto': nombre,
      'descripcion_producto': descripcion,
      'precio_producto': precio,
      'cantidad_producto': stock,
      'id_proveedor': idProveedor,
      'id_categoria': idCategoria,
      'imagen_url': imagenUrl,
    };
  }
}

// --- Modelo MovimientoCaja (ACTUALIZADO) ---
class MovimientoCaja {
  final int id; // <--- AÑADIDO
  final String tipo;
  final double monto;
  final String? motivo;
  final String? proveedor;
  final String? comentario;
  final DateTime fecha; // <--- AÑADIDO

  MovimientoCaja({
    required this.id, // <--- AÑADIDO
    required this.tipo,
    required this.monto,
    this.motivo,
    this.proveedor,
    this.comentario,
    required this.fecha, // <--- AÑADIDO
  });

  // Convertir a Map para enviar a la API (Add)
  Map<String, dynamic> toJson() {
    return {
      'tipo': tipo,
      'monto': monto,
      'motivo': motivo,
      'proveedor': proveedor,
      'comentario': comentario,
    };
  }

  // --- ¡NUEVO! fromJson (para recibir de la API) ---
  factory MovimientoCaja.fromJson(Map<String, dynamic> json) {
    return MovimientoCaja(
      id: json['id_movimientoCaja'] ?? 0,
      tipo: json['tipo'] ?? 'desconocido',
      monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
      motivo: json['motivo'],
      proveedor: json['proveedor'],
      comentario: json['comentario'],
      // Intenta parsear la fecha, si falla, usa la fecha actual
      fecha: DateTime.tryParse(json['fecha'] ?? '') ?? DateTime.now(),
    );
  }
}

// --- Modelo DetalleVenta ---
class DetalleVenta {
  final int id_producto;
  final double cantidad; // Usar double

  DetalleVenta({required this.id_producto, required this.cantidad});

  Map<String, dynamic> toJson() => {
        'id_producto': id_producto,
        'cantidad': cantidad,
      };
}

// --- ¡NUEVO! Modelo Categoria ---
class Categoria {
  final int id;
  final String nombre;

  Categoria({required this.id, required this.nombre});

  factory Categoria.fromJson(Map<String, dynamic> json) {
    return Categoria(
      id: json['id_categoria'],
      nombre: json['nombre_categoria'] ?? 'Sin Nombre',
    );
  }
}

// --- ¡NUEVO! Modelo Proveedor ---
class Proveedor {
  final int id;
  final String nombre;

  Proveedor({required this.id, required this.nombre});

  factory Proveedor.fromJson(Map<String, dynamic> json) {
    return Proveedor(
      id: json['id_proveedor'],
      nombre: json['nombre_proveedor'] ?? 'Sin Nombre',
    );
  }

  Future<bool> crearProveedor(
    String nombre, {
    String? telefono,
    String? direccion,
    String? correo,
  }) async {
    final url = Uri.parse('$_apiBaseUrl/proveedores');
    if (kDebugMode) {
      print('ApiService: POST $url');
      print('ApiService: Datos crearProveedor -> nombre: $nombre, telefono: $telefono, direccion: $direccion, correo: $correo');
    }

    final body = jsonEncode({
      'nombre_proveedor': nombre,
      'telefono_proveedor': telefono,
      'direccion_proveedor': direccion,
      'correo_proveedor': correo,
    });

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
      if (kDebugMode) {
        print('ApiService: Respuesta crearProveedor: ${response.statusCode} - ${response.body}');
      }
      // Acepta 201 (creado) o 200 si tu servidor responde así
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión (crearProveedor): $e');
      }
      return false;
    }
  }

  // --- (PUT) Actualizar un proveedor existente ---
  Future<bool> actualizarProveedor(
    int id,
    String nombre, {
    String? telefono,
    String? direccion,
    String? correo,
  }) async {
    final url = Uri.parse('$_apiBaseUrl/proveedores/$id');
    if (kDebugMode) {
      print('ApiService: PUT $url');
      print('ApiService: Datos actualizarProveedor -> id: $id, nombre: $nombre, telefono: $telefono, direccion: $direccion, correo: $correo');
    }

    final body = jsonEncode({
      'nombre_proveedor': nombre,
      'telefono_proveedor': telefono,
      'direccion_proveedor': direccion,
      'correo_proveedor': correo,
    });

    try {
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
      if (kDebugMode) {
        print('ApiService: Respuesta actualizarProveedor: ${response.statusCode} - ${response.body}');
      }
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión (actualizarProveedor): $e');
      }
      return false;
    }
  }

  // --- (DELETE) Eliminar proveedor ---
  Future<bool> eliminarProveedor(int id) async {
    final url = Uri.parse('$_apiBaseUrl/proveedores/$id');
    if (kDebugMode) {
      print('ApiService: DELETE $url');
    }
    try {
      final response = await http.delete(
        url,
        headers: {'Content-Type': 'application/json'},
      );
      if (kDebugMode) {
        print('ApiService: Respuesta eliminarProveedor: ${response.statusCode} - ${response.body}');
      }
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión (eliminarProveedor): $e');
      }
      return false;
    }
  }
}

// --- ¡NUEVO! Modelo ReporteVenta ---
// Para la lista de ventas en la página de reportes
class ReporteVenta {
  final int idPedido;
  final DateTime fechaPedido;
  final double totalPedido;
  final double cantidad;
  final String nombreProducto;

  ReporteVenta({
    required this.idPedido,
    required this.fechaPedido,
    required this.totalPedido,
    required this.cantidad,
    required this.nombreProducto,
  });

  factory ReporteVenta.fromJson(Map<String, dynamic> json) {
    return ReporteVenta(
      idPedido: json['id_pedido'],
      fechaPedido: DateTime.tryParse(json['fecha_pedido'] ?? '') ?? DateTime.now(),
      totalPedido: (json['total_pedido'] as num?)?.toDouble() ?? 0.0,
      cantidad: (json['cantidad'] as num?)?.toDouble() ?? 0.0,
      nombreProducto: json['nombre_producto'] ?? 'Producto no encontrado',
    );
  }
}

// --- ¡NUEVO! Modelo para los KPIs ---
// Para los totales en la página de reportes
class ReporteKPI {
  final double totalEntradas;
  final double totalSalidas;
  final double totalEnCaja;

  ReporteKPI({
    required this.totalEntradas,
    required this.totalSalidas,
    required this.totalEnCaja,
  });

   factory ReporteKPI.fromJson(Map<String, dynamic> json) {
    return ReporteKPI(
      totalEntradas: (json['totalEntradas'] as num?)?.toDouble() ?? 0.0,
      totalSalidas: (json['totalSalidas'] as num?)?.toDouble() ?? 0.0,
      totalEnCaja: (json['totalEnCaja'] as num?)?.toDouble() ?? 0.0,
    );
  }
}


class ApiService {
  static const String imageBaseUrl = '$baseDomain/public/images/';

  // --- Función de Login ---
  Future<Usuario?> login(String usuario, String contrasena) async {
  final url = Uri.parse('$_apiBaseUrl/login');

  try {
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'usuario': usuario, 'contrasena': contrasena}),
    );

    print("RESPUESTA LOGIN: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      return Usuario.fromJson(data['usuario']); // AHORA SÍ EXISTE
    }

    return null;
  } catch (e) {
    print("Error conexión login: $e");
    return null;
  }
}

  // --- Función de Registro ---
  Future<bool> register({
    required String codUsuario,
    required String nombre,
    required String email,
    required String contrasena,
    required int rol,
  }) async {
    final url = Uri.parse('$_apiBaseUrl/register');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'codUsuario': codUsuario,
          'nombre': nombre,
          'email': email,
          'contrasena': contrasena,
          'rol': rol,
        }),
      );
       if (response.statusCode == 200 || response.statusCode == 201) {
        if (kDebugMode) {
          print('Registro exitoso: ${response.body}');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('Error en el registro ${response.statusCode}: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión con la API (Register): $e');
      }
      return false;
    }
  }

  // --- Función para obtener Usuarios ---
   Future<List<Usuario>> getUsuarios() async {
    final url = Uri.parse('$_apiBaseUrl/usuarios');
    if (kDebugMode) {
      print("ApiService: GET $url");
    }
     try {
       final response = await http.get(url, headers: {'Content-Type': 'application/json'});
        if (kDebugMode) {
          print("ApiService: Respuesta getUsuarios: ${response.statusCode}");
        }
       if (response.statusCode == 200) {
         final Map<String, dynamic> data = jsonDecode(response.body);
         if (data['success'] == true && data['usuarios'] is List) {
           List<dynamic> listaJson = data['usuarios'];
           return listaJson.map((json) => Usuario.fromJson(json)).toList();
         } else {
           if (kDebugMode) {
             print('Respuesta API inesperada (getUsuarios): ${response.body}');
           }
           return [];
         }
       } else {
         if (kDebugMode) {
           print('Error HTTP (getUsuarios) ${response.statusCode}: ${response.body}');
         }
         return [];
       }
     } catch (e) {
       if (kDebugMode) {
         print('Error de conexión (getUsuarios): $e');
       }
       throw Exception('Fallo al cargar usuarios: $e');
     }
  }

      // --- (POST) Crear un nuevo usuario (registro) ---
  Future<bool> crearUsuario(Map<String, dynamic> data) async {
    final url = Uri.parse('$_apiBaseUrl/register');
    if (kDebugMode) {
      print('ApiService: POST $url');
      print('ApiService: crearUsuario -> $data');
    }

    final body = jsonEncode({
      'codUsuario': data['codUsuario'],
      'nombre': data['nombre'],
      'email': data['email'],
      'contrasena': data['contrasena'],
      'rol': data['rol'],
    });

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
      if (kDebugMode) {
        print('ApiService: Respuesta crearUsuario: ${response.statusCode} - ${response.body}');
      }
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      if (kDebugMode) print('Error de conexión (crearUsuario): $e');
      return false;
    }
  }

  // --- (PUT) Actualizar usuario existente ---
  Future<bool> actualizarUsuario(int id, Map<String, dynamic> data) async {
    final url = Uri.parse('$_apiBaseUrl/usuarios/$id');
    if (kDebugMode) {
      print('ApiService: PUT $url');
      print('ApiService: actualizarUsuario -> id:$id data:$data');
    }

    final body = jsonEncode({
      'nombre_completo': data['nombre_completo'] ?? data['nombre'],
      'email': data['email'],
      'contrasena': data['contrasena'],
      'rol': data['rol'] ?? data['id_rol'],
    });

    try {
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
      if (kDebugMode) {
        print('ApiService: Respuesta actualizarUsuario: ${response.statusCode} - ${response.body}');
      }
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) print('Error de conexión (actualizarUsuario): $e');
      return false;
    }
  }

  // --- (DELETE) Eliminar usuario ---
  Future<bool> eliminarUsuario(int id) async {
    final url = Uri.parse('$_apiBaseUrl/usuarios/$id');
    if (kDebugMode) {
      print('ApiService: DELETE $url');
    }
    try {
      final response = await http.delete(
        url,
        headers: {'Content-Type': 'application/json'},
      );
      if (kDebugMode) {
        print('ApiService: Respuesta eliminarUsuario: ${response.statusCode} - ${response.body}');
      }
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) print('Error de conexión (eliminarUsuario): $e');
      return false;
    }
  }

  // --- Función para obtener Productos ---
  Future<List<Producto>> getProductos() async {
    final url = Uri.parse('$_apiBaseUrl/productos');
    if (kDebugMode) {
      print('Llamando a: $url');
    }
    try {
      final response = await http.get(url, headers: {'Content-Type': 'application/json'});
      if (kDebugMode) {
        print('Respuesta de /productos: ${response.statusCode}');
      }
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['productos'] is List) {
          List<dynamic> listaJson = data['productos'];
          if (listaJson.isNotEmpty && kDebugMode) { print('Primer producto JSON: ${listaJson[0]}'); }
          List<Producto> productos = [];
          for (var json in listaJson) {
            try {
              productos.add(Producto.fromJson(json));
            } catch (e) { if (kDebugMode) {
              print("Error al parsear producto JSON: $json - Error: $e");
            } }
          }
          return productos;
        } else { if (kDebugMode) {
          print('Respuesta API inesperada (getProductos): ${response.body}');
        } return []; }
      } else { if (kDebugMode) {
        print('Error HTTP (getProductos) ${response.statusCode}: ${response.body}');
      } return []; }
    } catch (e) { if (kDebugMode) {
      print('Error de conexión (getProductos): $e');
    } throw Exception('Fallo al cargar productos: $e'); }
  }

   // --- Función para añadir Movimiento de Caja ---
   Future<bool> addMovimientoCaja(MovimientoCaja movimiento) async {
      final url = Uri.parse('$_apiBaseUrl/movimientos');
      if (kDebugMode) {
        print("ApiService: POST $url");
      }
      if (kDebugMode) {
        print("Enviando datos Movimiento: ${movimiento.toJson()}");
      }
      try {
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(movimiento.toJson()),
        );
         if (kDebugMode) {
           print("ApiService: Respuesta addMovimientoCaja: ${response.statusCode}");
         }
         if (kDebugMode) {
           print("Respuesta Body: ${response.body}");
         }
        return response.statusCode == 201;
      } catch (e) {
        if (kDebugMode) {
          print('Error de conexión (addMovimientoCaja): $e');
        }
        return false;
      }
   }

   Future<List<MovimientoCaja>> getHistorialCaja({
    DateTime? inicio,
    DateTime? fin,
    String tipo = "todos",
    String usuario = "todos",
  }) async {

    final queryParams = {
      if (inicio != null) "inicio": inicio.toIso8601String(),
      if (fin != null) "fin": fin.toIso8601String(),
      "tipo": tipo,
      "usuario": usuario,
    };

    final url = Uri.parse('$_apiBaseUrl/historial-caja')
        .replace(queryParameters: queryParams);

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final lista = data['movimientos'] as List<dynamic>;
      return lista.map((e) => MovimientoCaja.fromJson(e)).toList();
    }

    throw Exception('Error al obtener historial de caja');
  }



  // --- Función para crear Compra (Venta) ---
  Future<Map<String, dynamic>> crearCompra({
    required int idUsuario,
    required double totalPedido, // Tu API SÍ espera 'total_pedido'
    required List<DetalleVenta> detalles, // Tu API SÍ espera 'detalles'
  }) async {
    final url = Uri.parse('$_apiBaseUrl/comprar');
    if (kDebugMode) {
      print("ApiService: POST $url");
    }

    final body = jsonEncode({
      'id_usuario': idUsuario,
      'total_pedido': totalPedido,
      'detalles': detalles.map((d) => d.toJson()).toList(),
    });

    if (kDebugMode) {
      print("Enviando datos Compra: $body");
    }

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (kDebugMode) {
        print("ApiService: Respuesta crearCompra: ${response.statusCode}");
      }
      if (kDebugMode) {
        print("Respuesta Body: ${response.body}");
      }

      Map<String, dynamic> responseData = {};
        try {
          responseData = jsonDecode(response.body);
        } catch(e) {
          if (kDebugMode) {
            print("Error decodificando respuesta JSON: $e");
          }
          responseData = {'message': response.body.isNotEmpty ? response.body : 'Respuesta inválida del servidor.'};
        }

      return {
        'success': response.statusCode == 201,
        'statusCode': response.statusCode,
        'data': responseData,
      };

    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión/parseo en crearCompra: $e');
      }
      return {
        'success': false,
        'statusCode': -1,
        'data': {'message': 'Error de conexión con la API.'}
      };
    }
  }


  // -----------------------------------------------------------------
  // --- ¡FUNCIONES PARA REPORTES Y GESTIÓN DE INVENTARIO! ---
  // -----------------------------------------------------------------

  // --- (CREATE) Añadir un nuevo producto ---
  Future<bool> addProducto(Producto producto) async {
    final url = Uri.parse('$_apiBaseUrl/productos');
    if (kDebugMode) {
      print("ApiService: POST $url");
      print("ApiService: Enviando datos: ${jsonEncode(producto.toJson())}");
    }
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(producto.toJson()),
      );
      if (kDebugMode) {
        print("ApiService: Respuesta addProducto: ${response.statusCode} - ${response.body}");
      }
      return response.statusCode == 201; 
    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión (addProducto): $e');
      }
      return false;
    }
  }

  // --- (UPDATE) Actualizar un producto existente ---
  Future<bool> updateProducto(int id, Producto producto) async {
    final url = Uri.parse('$_apiBaseUrl/productos/$id');
    if (kDebugMode) {
      print("ApiService: PUT $url");
      print("ApiService: Enviando datos: ${jsonEncode(producto.toJson())}");
    }
    try {
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(producto.toJson()),
      );
      if (kDebugMode) {
        print("ApiService: Respuesta updateProducto: ${response.statusCode} - ${response.body}");
      }
      return response.statusCode == 200; 
    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión (updateProducto): $e');
      }
      return false;
    }
  }

  // --- (DELETE) Eliminar un producto ---
  Future<bool> deleteProducto(int id) async {
    final url = Uri.parse('$_apiBaseUrl/productos/$id');
    if (kDebugMode) {
      print("ApiService: DELETE $url");
    }
    try {
      final response = await http.delete(
        url,
        headers: {'Content-Type': 'application/json'},
      );
      if (kDebugMode) {
        print("ApiService: Respuesta deleteProducto: ${response.statusCode} - ${response.body}");
      }
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión (deleteProducto): $e');
      }
      return false;
    }
  }


  // --- (GET) Obtener todas las categorías ---
  Future<List<Categoria>> getCategorias() async {
    final url = Uri.parse('$_apiBaseUrl/categorias'); 
    if (kDebugMode) {
      print('Llamando a: $url');
    }
    try {
      final response = await http.get(url, headers: {'Content-Type': 'application/json'});
      if (kDebugMode) {
        print('Respuesta de /categorias: ${response.statusCode}');
      }
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['categorias'] is List) {
          List<dynamic> listaJson = data['categorias'];
          return listaJson.map((json) => Categoria.fromJson(json)).toList();
        } else {
          if (kDebugMode) print('Respuesta API inesperada (getCategorias): ${response.body}');
          return [];
        }
      } else {
        if (kDebugMode) print('Error HTTP (getCategorias) ${response.statusCode}: ${response.body}');
        return [];
      }
    } catch (e) {
      if (kDebugMode) print('Error de conexión (getCategorias): $e');
      throw Exception('Fallo al cargar categorías: $e');
    }
  }

  // --- (GET) Obtener todos los proveedores ---
  Future<List<Proveedor>> getProveedores() async {
    final url = Uri.parse('$_apiBaseUrl/proveedores');
    if (kDebugMode) {
      print('Llamando a: $url');
    }
    try {
      final response = await http.get(url, headers: {'Content-Type': 'application/json'});
      if (kDebugMode) {
        print('Respuesta de /proveedores: ${response.statusCode}');
      }
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['proveedores'] is List) {
          List<dynamic> listaJson = data['proveedores'];
          return listaJson.map((json) => Proveedor.fromJson(json)).toList();
        } else {
          if (kDebugMode) print('Respuesta API inesperada (getProveedores): ${response.body}');
          return [];
        }
      } else {
        if (kDebugMode) print('Error HTTP (getProveedores) ${response.statusCode}: ${response.body}');
        return [];
      }
    } catch (e) {
      if (kDebugMode) print('Error de conexión (getProveedores): $e');
      throw Exception('Fallo al cargar proveedores: $e');
    }
  }

  // --- (POST) Enviar factura por correo ---
  Future<Map<String, dynamic>> enviarFactura({
    required String nombre,
    required String correo,
    required double total,
  }) async {
    final url = Uri.parse('$_apiBaseUrl/enviar-factura');
    if (kDebugMode) {
      print("ApiService: POST $url");
    }
    final body = jsonEncode({
      'nombre': nombre,
      'correo': correo,
      'total': total,
    });
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
      if (kDebugMode) {
        print("ApiService: Respuesta enviarFactura: ${response.statusCode} - ${response.body}");
      }
      Map<String, dynamic> responseData = {};
      try {
        responseData = jsonDecode(response.body);
      } catch (e) {
        responseData = {'message': response.body};
      }
      return {
        'success': response.statusCode == 200,
        'statusCode': response.statusCode,
        'data': responseData,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error de conexión (enviarFactura): $e');
      }
      return {
        'success': false,
        'statusCode': -1,
        'data': {'message': 'Error de conexión con la API.'}
      };
    }
  }

  // -----------------------------------------------------------------
  // --- ¡FUNCIONES ESPECIALES PARA LA PÁGINA DE REPORTES! ---
  // -----------------------------------------------------------------

  /// --- (GET) Obtiene los KPIs (Neto, Entradas, Salidas) para una fecha ---
  /// Llama a: GET /api/caja/total/:fecha?
  Future<ReporteKPI> getReporteKPIs(String fecha) async {
    // La fecha debe estar en formato YYYY-MM-DD
    final url = Uri.parse('$_apiBaseUrl/caja/total/$fecha'); 
    if (kDebugMode) {
      print("ApiService: GET $url");
    }
    try {
      final response = await http.get(url, headers: {'Content-Type': 'application/json'});
      if (kDebugMode) {
        print("ApiService: Respuesta getReporteKPIs: ${response.statusCode}");
      }
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (kDebugMode) {
          print("Datos recibidos (getReporteKPIs): $data");
        }
        if (data['success'] == true) {
           // Devuelve el objeto KPI completo
           return ReporteKPI.fromJson(data);
        } else {
          print('Respuesta API inesperada (getReporteKPIs): ${response.body}');
          throw Exception('Respuesta API inesperada (getReporteKPIs)');
        }
      } else {
        print('Error HTTP (getReporteKPIs) ${response.statusCode}: ${response.body}');
        throw Exception('Error HTTP (getReporteKPIs)');
      }
    } catch (e) {
      print('Error de conexión (getReporteKPIs): $e');
      throw Exception('Fallo al cargar KPIs: $e');
    }
  }

  /// --- (GET) Obtiene los pedidos detallados para una fecha ---
  /// Llama a: GET /api/pedidos/fecha/:fecha?
  Future<List<ReporteVenta>> getPedidosPorFecha(String fecha) async {
    final url = Uri.parse('$_apiBaseUrl/pedidos/fecha/$fecha');
    if (kDebugMode) { print('Llamando a: $url'); }

    try {
      final response = await http.get(url, headers: {'Content-Type': 'application/json'});
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['pedidos'] is List) {
          List<dynamic> listaJson = data['pedidos'];
          return listaJson.map((json) => ReporteVenta.fromJson(json)).toList();
        } else {
          if (kDebugMode) print('Respuesta API inesperada (getPedidosPorFecha): ${response.body}');
          return [];
        }
      } else {
         if (kDebugMode) print('Error HTTP (getPedidosPorFecha) ${response.statusCode}: ${response.body}');
         return [];
      }
    } catch (e) {
       if (kDebugMode) print('Error de conexión (getPedidosPorFecha): $e');
       throw Exception('Fallo al cargar pedidos: $e');
    }
  }

  /// --- (GET) Obtiene los movimientos manuales para una fecha ---
  /// Llama a: GET /api/movimientos/:fecha?
  Future<List<MovimientoCaja>> getMovimientosPorFecha(String fecha) async {
    final url = Uri.parse('$_apiBaseUrl/movimientos/$fecha');
    if (kDebugMode) { print('Llamando a: $url'); }

    try {
      final response = await http.get(url, headers: {'Content-Type': 'application/json'});
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['movimientos'] is List) {
          List<dynamic> listaJson = data['movimientos'];
          // Actualiza el constructor fromJson de MovimientoCaja si es necesario
          return listaJson.map((json) => MovimientoCaja.fromJson(json)).toList();
        } else {
           if (kDebugMode) print('Respuesta API inesperada (getMovimientosPorFecha): ${response.body}');
           return [];
        }
      } else {
         if (kDebugMode) print('Error HTTP (getMovimientosPorFecha) ${response.statusCode}: ${response.body}');
         return [];
      }
    } catch (e) {
       if (kDebugMode) print('Error de conexión (getMovimientosPorFecha): $e');
       throw Exception('Fallo al cargar movimientos: $e');
    }
  }

} // Fin ApiService

