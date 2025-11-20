import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import 'package:tewu_flutter/api_service.dart';
import 'package:intl/intl.dart';


class HistorialCajasPage extends StatefulWidget {
  const HistorialCajasPage({Key? key}) : super(key: key);

  @override
  _HistorialCajasPageState createState() => _HistorialCajasPageState();
}

class _HistorialCajasPageState extends State<HistorialCajasPage> {
  final ApiService _apiService = ApiService();

  DateTime? fechaInicio;
  DateTime? fechaFin;
  String tipo = "todos"; // entrada / salida / todos
  String usuario = "todos";

  Future<List<MovimientoCaja>>? _futureMovimientos;

  @override
  void initState() {
    super.initState();
    _cargarMovimientos();
  }

  void _cargarMovimientos() {
  setState(() {
    _futureMovimientos = _apiService.getHistorialCaja(
      inicio: fechaInicio,
      fin: fechaFin,
      tipo: tipo,
      usuario: usuario,
    );
  });
}






  Future<void> _selectFechaInicio() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: fechaInicio ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => fechaInicio = picked);
      _cargarMovimientos();
    }
  }

  Future<void> _selectFechaFin() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: fechaFin ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => fechaFin = picked);
      _cargarMovimientos();
    }
  }

  Future<void> _exportarCSV(List<MovimientoCaja> lista) async {
    List<List<dynamic>> rows = [
      ["Fecha", "Tipo", "Monto", "Motivo", "Comentario"]
    ];

    for (var mov in lista) {
      rows.add([
        mov.fecha,
        mov.tipo,
        mov.monto,
        mov.motivo ?? '',
        mov.comentario ?? '',
      ]);
    }

    String csv = const ListToCsvConverter().convert(rows);

    final dir = await getApplicationDocumentsDirectory();
    final file = File("${dir.path}/historial_caja.csv");

    await file.writeAsString(csv);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("CSV exportado en: ${file.path}")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Historial de Caja"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: Column(
        children: [
          _buildFiltros(),
          Expanded(
            child: FutureBuilder<List<MovimientoCaja>>(
              future: _futureMovimientos,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                final movimientos = snapshot.data ?? [];

                if (movimientos.isEmpty) {
                  return const Center(child: Text("No hay movimientos"));
                }

                return Column(
                  children: [
                    _buildTotales(movimientos),
                    Expanded(child: _buildLista(movimientos)),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.file_download),
                      label: const Text("Exportar CSV"),
                      onPressed: () => _exportarCSV(movimientos),
                    ),
                    const SizedBox(height: 10),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltros() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _selectFechaInicio,
                  child: Text(
                    fechaInicio != null
                        ? "Inicio: ${DateFormat.yMd().format(fechaInicio!)}"
                        : "Fecha inicio",
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _selectFechaFin,
                  child: Text(
                    fechaFin != null
                        ? "Fin: ${DateFormat.yMd().format(fechaFin!)}"
                        : "Fecha fin",
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField(
                  value: tipo,
                  items: const [
                    DropdownMenuItem(value: "todos", child: Text("Todos")),
                    DropdownMenuItem(value: "entrada", child: Text("Entradas")),
                    DropdownMenuItem(value: "salida", child: Text("Salidas")),
                  ],
                  onChanged: (v) {
                    tipo = v.toString();
                    _cargarMovimientos();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField(
                  value: usuario,
                  items: const [
                    DropdownMenuItem(value: "todos", child: Text("Todos")),
                    DropdownMenuItem(value: "admin", child: Text("Admin")),
                    DropdownMenuItem(value: "empleado", child: Text("Empleado")),
                  ],
                  onChanged: (v) {
                    usuario = v.toString();
                    _cargarMovimientos();
                  },
                ),
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLista(List<MovimientoCaja> lista) {
    return ListView.separated(
      itemCount: lista.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final mov = lista[index];
        final color = mov.tipo == "entrada" ? Colors.green : Colors.red;

        return ListTile(
          leading: Icon(
            mov.tipo == "entrada" ? Icons.arrow_downward : Icons.arrow_upward,
            color: color,
          ),
          title: Text(
            "\$${mov.monto.toStringAsFixed(2)}",
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
          subtitle: Text(
            "${mov.motivo ?? ''}\n${mov.comentario ?? ''}",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(
            DateFormat("dd/MM HH:mm").format(mov.fecha),
          ),
        );
      },
    );
  }

  Widget _buildTotales(List<MovimientoCaja> lista) {
    double entradas = 0;
    double salidas = 0;

    for (var mov in lista) {
      if (mov.tipo == "entrada") entradas += mov.monto;
      if (mov.tipo == "salida") salidas += mov.monto;
    }

    return Container(
      padding: const EdgeInsets.all(15),
      color: Colors.grey[200],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _totalBox("Entradas", entradas, Colors.green),
          _totalBox("Salidas", salidas, Colors.red),
          _totalBox("Balance", entradas - salidas, Colors.blue),
        ],
      ),
    );
  }

  Widget _totalBox(String label, double valor, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12)),
        Text(
          "\$${valor.toStringAsFixed(2)}",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: color,
          ),
        ),
      ],
    );
  }
}
