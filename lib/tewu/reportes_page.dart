import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Para formatear fechas y moneda
import 'package:tewu_flutter/api_service.dart'; // Importa tu servicio

class ReportesPage extends StatefulWidget {
  const ReportesPage({Key? key}) : super(key: key);

  @override
  _ReportesPageState createState() => _ReportesPageState();
}

class _ReportesPageState extends State<ReportesPage> with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  // --- Estado (RESTAURADO) ---
  DateTime _selectedDate = DateTime.now();
  Future<ReporteKPI>? _kpiFuture;
  Future<List<ReporteVenta>>? _ventasFuture;
  Future<List<MovimientoCaja>>? _movimientosFuture;

  // Formateador de moneda (RESTAURADO)
  final currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Cargar los datos para el día actual al iniciar
    _loadDataForDate(_selectedDate); // <-- CAMBIO
  }

  // --- Lógica de Carga de Datos (RESTAURADA) ---
  void _loadDataForDate(DateTime date) {
    // Convierte la fecha a formato YYYY-MM-DD
    final String fechaQuery = DateFormat('yyyy-MM-dd').format(date);
    
    setState(() {
      // Reinicia los futures para que FutureBuilder se reconstruya
      _kpiFuture = _apiService.getReporteKPIs(fechaQuery);
      _ventasFuture = _apiService.getPedidosPorFecha(fechaQuery);
      _movimientosFuture = _apiService.getMovimientosPorFecha(fechaQuery);
    });
  }

  // --- Selector de Fecha (RESTAURADO) ---
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      locale: const Locale('es', 'MX'), 
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _loadDataForDate(picked); // Vuelve a cargar todos los datos con la nueva fecha
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100], // Fondo gris claro
      appBar: AppBar(
        title: const Text('Reporte de Ventas'), // Título restaurado
        elevation: 1,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        // Se quita el botón de refresh, el date picker lo maneja
      ),
      body: Column(
        children: [
          // --- Selector de Fecha (RESTAURADO) ---
          _buildDatePicker(),
          
          // --- Tarjetas KPI ---
          _buildKpiCards(),
          
          // --- Pestañas ---
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.cyan[700],
              unselectedLabelColor: Colors.grey[600],
              indicatorColor: Colors.cyan[700],
              indicatorWeight: 3.0,
              tabs: const [
                Tab(
                  icon: Icon(Icons.receipt_long_outlined),
                  text: 'Ventas del Día',
                ),
                Tab(
                  icon: Icon(Icons.swap_horiz_outlined),
                  text: 'Movimientos de Caja',
                ),
              ],
            ),
          ),
          
          // --- Vista de Pestañas ---
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildVentasTab(),
                _buildMovimientosTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Widget Selector de Fecha (RESTAURADO) ---
  Widget _buildDatePicker() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Mostrando reporte para:',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey[700]),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text(
              // Formato '27 oct 2025'
              DateFormat.yMMMd('es_MX').format(_selectedDate), 
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[200],
              foregroundColor: Colors.black87,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
            onPressed: () => _selectDate(context),
          ),
        ],
      ),
    );
  }

  // --- Widget Tarjetas KPI ---
  Widget _buildKpiCards() {
    return FutureBuilder<ReporteKPI>(
      future: _kpiFuture,
      builder: (context, snapshot) {
        // --- Estado de Carga ---
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40.0, horizontal: 16.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        // --- Estado de Error ---
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Center(child: Text('Error al cargar KPIs: ${snapshot.error}', style: const TextStyle(color: Colors.red))),
          );
        }
        // --- Estado con Datos ---
        if (snapshot.hasData) {
          final kpis = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(child: _buildKpiCard('VENTAS (ENTRADAS)', kpis.totalEntradas, Colors.green, Icons.arrow_downward)),
                const SizedBox(width: 12),
                Expanded(child: _buildKpiCard('GASTOS (SALIDAS)', kpis.totalSalidas, Colors.red, Icons.arrow_upward)),
                const SizedBox(width: 12),
                Expanded(child: _buildKpiCard('GANANCIA NETA', kpis.totalEnCaja, Colors.cyan.shade700, Icons.attach_money)),
              ],
            ),
          );
        }
        return Container(); // Fallback
      },
    );
  }

  Widget _buildKpiCard(String titulo, double valor, Color color, IconData icon) {
    return Card(
      elevation: 2.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(titulo, style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w600)),
                Icon(icon, color: color, size: 18),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              // --- ¡CAMBIO! Formateo de moneda restaurado ---
              currencyFormat.format(valor),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }

  // --- Widget Pestaña de Ventas ---
  Widget _buildVentasTab() {
    return FutureBuilder<List<ReporteVenta>>(
      future: _ventasFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error al cargar ventas: ${snapshot.error}'));
        }
        final ventas = snapshot.data ?? [];
        if (ventas.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                 Icon(Icons.receipt_long_outlined, size: 60, color: Colors.grey),
                 SizedBox(height: 16),
                 Text('No se registraron ventas en esta fecha.', style: TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          );
        }

        // Agrupar por id_pedido
        Map<int, List<ReporteVenta>> pedidosAgrupados = {};
        for (var venta in ventas) {
          pedidosAgrupados.putIfAbsent(venta.idPedido, () => []).add(venta);
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16.0),
          itemCount: pedidosAgrupados.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            int pedidoId = pedidosAgrupados.keys.elementAt(index);
            List<ReporteVenta> items = pedidosAgrupados[pedidoId]!;
            ReporteVenta primerItem = items.first;

            // --- Formateo de hora restaurado ---
            final String horaString = DateFormat.jm('es_MX').format(primerItem.fechaPedido.toLocal());

            return Card(
              elevation: 1.0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
              clipBehavior: Clip.antiAlias,
              margin: EdgeInsets.zero,
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                title: Text('Pedido #${primerItem.idPedido}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                subtitle: Text(horaString), // <-- CAMBIO
                trailing: Text(
                  // --- ¡CAMBIO! Formateo de moneda restaurado ---
                  currencyFormat.format(primerItem.totalPedido),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                ),
                children: items.map((item) => ListTile(
                  dense: true,
                  title: Text(item.nombreProducto),
                  trailing: Text('Cant: ${item.cantidad.toStringAsFixed(1)}'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 0),
                )).toList(),
              ),
            );
          },
        );
      },
    );
  }

  // --- Widget Pestaña de Movimientos ---
  Widget _buildMovimientosTab() {
    return FutureBuilder<List<MovimientoCaja>>(
      future: _movimientosFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error al cargar movimientos: ${snapshot.error}'));
        }
        final movimientos = snapshot.data ?? [];
        if (movimientos.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                 Icon(Icons.swap_horiz_outlined, size: 60, color: Colors.grey),
                 SizedBox(height: 16),
                 Text('No se registraron movimientos manuales en esta fecha.', style: TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: movimientos.length,
          itemBuilder: (context, index) {
            final mov = movimientos[index];
            final bool isEntrada = mov.tipo == 'entrada';
            final Color color = isEntrada ? Colors.green : Colors.red;
            final IconData icon = isEntrada ? Icons.arrow_downward : Icons.arrow_upward;

            return Card(
              elevation: 1.0,
              margin: const EdgeInsets.symmetric(vertical: 4.0),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
              child: ListTile(
                leading: Icon(icon, color: color, size: 28),
                title: Text(mov.motivo ?? (isEntrada ? 'Entrada Manual' : 'Salida Manual'), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  mov.comentario ?? mov.proveedor ?? 'Sin detalles',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  // --- ¡CAMBIO! Formateo de moneda restaurado ---
                  '${isEntrada ? '+' : '-'} ${currencyFormat.format(mov.monto)}',
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

