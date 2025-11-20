import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:tewu_flutter/api_service.dart'; // <-- 1. Importar ApiService
import 'package:intl/intl.dart'; // Para formatear la fecha de la API
import 'package:tewu_flutter/tewu/proveedores_page.dart';
import 'package:tewu_flutter/tewu/usuarios_page.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({Key? key}) : super(key: key);

  @override
  _AdminPageState createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final ApiService _apiService = ApiService();
  
  // --- 2. Variables de Estado ---
  Future<ReporteKPI>? _kpiFuture;
  bool _isDialogLoading = false; // Para los diálogos

  @override
  void initState() {
    super.initState();
    // 3. Cargar datos al iniciar
    _cargarTotalCaja();
  }

  // --- 4. Función para Cargar/Recargar el total ---
  void _cargarTotalCaja() {
    // Obtiene la fecha de HOY en formato YYYY-MM-DD
    final String fechaQuery = DateFormat('yyyy-MM-dd').format(DateTime.now());
    setState(() {
      _kpiFuture = _apiService.getReporteKPIs(fechaQuery);
    });
  }

  // --- 5. Función de SnackBar Personalizado ---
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

  // --- MÉTODOS DE NAVEGACIÓN (SIMULADOS) ---
  void _navegarA(BuildContext context, String pantalla) {
    // TODO: Implementar navegación real (ej. con Navigator.push)
    _showCustomSnackBar('Navegando a la sección de $pantalla...');
  }

  // --- DIÁLOGO PARA ENTRADA/SALIDA DE EFECTIVO (MODIFICADO) ---
  void _mostrarDialogoEfectivo(BuildContext context, String tipo) {
    final _formKey = GlobalKey<FormState>();
    final TextEditingController _montoController = TextEditingController();
    final TextEditingController _comentarioController = TextEditingController();
    // Específicos de Salida
    final TextEditingController _proveedorController = TextEditingController();
    String? _tipoSalidaSeleccionado;
    final List<String> _opcionesSalida = ['Pago a proveedor', 'Servicios (luz, agua)', 'Sueldos', 'Otros'];

    showDialog(
      context: context,
      barrierDismissible: !_isDialogLoading, // No cerrar si está cargando
      builder: (BuildContext context) {
        return StatefulBuilder( // Para el estado de carga y dropdown
          builder: (context, setDialogState) {

            // --- Lógica para guardar el movimiento ---
            Future<void> _guardarMovimiento() async {
              if (!_formKey.currentState!.validate()) return;
              if (_isDialogLoading) return;

              setDialogState(() { _isDialogLoading = true; });

              try {
                double monto = double.parse(_montoController.text);
                MovimientoCaja movimiento = MovimientoCaja(
                  id: 0, // <-- AÑADIDO: ID de marcador de posición (la API lo ignora)
                  fecha: DateTime.now(), // <-- AÑADIDO: Fecha de marcador de posición (la API la ignora)
                  tipo: tipo.toLowerCase(), // 'entrada' o 'salida'
                  monto: monto,
                  motivo: tipo == 'Salida' ? _tipoSalidaSeleccionado : 'Entrada manual',
                  proveedor: tipo == 'Salida' && _tipoSalidaSeleccionado == 'Pago a proveedor'
                              ? _proveedorController.text
                              : null,
                  comentario: _comentarioController.text,
                );

                bool exito = await _apiService.addMovimientoCaja(movimiento);

                if (!mounted) return;

                if (exito) {
                   _showCustomSnackBar('Movimiento registrado', backgroundColor: Colors.green);
                   Navigator.of(context).pop(); // Cerrar diálogo
                   _cargarTotalCaja(); // ¡Recargar el total!
                } else {
                   _showCustomSnackBar('Error al registrar movimiento', backgroundColor: Colors.redAccent);
                }
              } catch (e) {
                 _showCustomSnackBar('Error: ${e.toString()}', backgroundColor: Colors.redAccent);
              } finally {
                 if (mounted) {
                   setDialogState(() { _isDialogLoading = false; });
                 }
              }
            }
            // --- Fin lógica guardar ---

            return AlertDialog(
              title: Text('$tipo de Efectivo'),
              content: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Campos específicos para 'Salida'
                      if (tipo == 'Salida') ...[
                        DropdownButtonFormField<String>(
                          value: _tipoSalidaSeleccionado,
                          hint: const Text('Seleccione tipo de salida *'),
                          isExpanded: true,
                          items: _opcionesSalida.map((String valor) {
                            return DropdownMenuItem<String>(value: valor, child: Text(valor));
                          }).toList(),
                          onChanged: (valor) {
                            setDialogState(() { _tipoSalidaSeleccionado = valor; });
                          },
                          validator: (value) => value == null ? 'Campo requerido' : null,
                        ),
                        const SizedBox(height: 16),
                        if (_tipoSalidaSeleccionado == 'Pago a proveedor')
                          TextFormField(
                            controller: _proveedorController,
                            decoration: const InputDecoration(labelText: 'Nombre del Proveedor (Opcional)'),
                          ),
                        if (_tipoSalidaSeleccionado == 'Pago a proveedor')
                          const SizedBox(height: 16),
                      ],

                      // Campos comunes
                      TextFormField(
                        controller: _comentarioController,
                        decoration: InputDecoration(labelText: tipo == 'Entrada' ? 'Motivo (Opcional)' : 'Comentario (Opcional)'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _montoController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Monto *', prefixText: '\$ '),
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Ingrese un monto';
                          if (double.tryParse(value) == null || double.parse(value) <= 0) return 'Monto inválido';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: _isDialogLoading ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: _isDialogLoading ? null : _guardarMovimiento, // <-- ¡CAMBIO AQUÍ!
                  child: _isDialogLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(tipo == 'Entrada' ? 'Confirmar Entrada' : 'Confirmar Salida'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: () async {
          _cargarTotalCaja(); // Lógica de recarga al deslizar
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(), // Permite deslizar siempre
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- TÍTULO DE LA PÁGINA ---
              Text(
                'Panel de Administrador',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 24.0),

              // --- TARJETA DE ESTADO DE CAJA (AHORA DINÁMICA) ---
              _buildTarjetaCaja(context),
              const SizedBox(height: 32.0),

              // --- CUADRÍCULA DE MÓCULOS ---
              GridView.count(
                crossAxisCount: 3,
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildTarjetaModulo(
                    context,
                    icono: Icons.inventory_2_outlined,
                    titulo: 'Administrar Proveedores',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ProveedoresPage()),
                      );
                    },
                  ),
                  _buildTarjetaModulo(
                    context,
                    icono: Icons.people_alt_outlined,
                    titulo: 'Administrar Usuarios',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const UsuariosPage()),
                      );
                    },
                  ),/*
                  _buildTarjetaModulo(
                    context,
                    icono: Icons.point_of_sale_outlined,
                    titulo: 'Administrar Reportes',
                    onTap: () => _navegarA(context, 'Cajas'),
                  ),
                  _buildTarjetaModulo(
                    context,
                    icono: Icons.cancel_outlined,
                    titulo: 'Cancelar Venta',
                    color: Colors.orange.shade700,
                    onTap: () => _navegarA(context, 'Cancelación de Venta'),
                  ),
                  _buildTarjetaModulo(
                    context,
                    icono: Icons.local_offer_outlined,
                    titulo: 'Promociones',
                    onTap: () => _navegarA(context, 'Promociones'),
                  ),
                  _buildTarjetaModulo(
                    context,
                    icono: Icons.book_outlined,
                    titulo: 'Módulo de Fiado',
                    color: Colors.blue.shade700,
                    onTap: () => _navegarA(context, 'Fiado'),
                  ),*/
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGETS AUXILIARES ---

  Widget _buildTarjetaCaja(BuildContext context) {
    return Card(
      elevation: 4.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Columna para el total en caja
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL EN CAJA (HOY)',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                ),
                const SizedBox(height: 8.0),
                
                // --- 6. Widget dinámico (Carga o Muestra total) ---
                FutureBuilder<ReporteKPI>(
                  future: _kpiFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox(
                        height: 36, // Altura similar al texto
                        width: 36,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      );
                    }
                    if (snapshot.hasError) {
                      return Text(
                        'Error',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                            ),
                      );
                    }
                    if (snapshot.hasData) {
                      return Text(
                        // Muestra el total de caja del API
                        '\$${snapshot.data!.totalEnCaja.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: Colors.cyan,
                              fontWeight: FontWeight.bold,
                            ),
                      );
                    }
                    return const Text(
                      '\$0.00', // Estado inicial o por defecto
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.grey),
                    );
                  },
                ),
              ],
            ),
            // Botones de acción (ahora llaman a la API)
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _isDialogLoading ? null : () => _mostrarDialogoEfectivo(context, 'Entrada'),
                  icon: const Icon(Icons.arrow_downward),
                  label: const Text('Entrada'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                ),
                const SizedBox(width: 12.0),
                ElevatedButton.icon(
                  onPressed: _isDialogLoading ? null : () => _mostrarDialogoEfectivo(context, 'Salida'),
                  icon: const Icon(Icons.arrow_upward),
                  label: const Text('Salida'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTarjetaModulo(BuildContext context, {
    required IconData icono,
    required String titulo,
    required VoidCallback onTap,
    Color? color,
  }) {
    final Color colorPrincipal = color ?? Colors.black;

    return Card(
      elevation: 2.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, size: 40.0, color: colorPrincipal),
            const SizedBox(height: 12.0),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}



