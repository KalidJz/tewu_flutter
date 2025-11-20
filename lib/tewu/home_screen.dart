import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'package:tewu_flutter/api_service.dart';

import 'package:tewu_flutter/tewu/ventas_page.dart';
import 'package:tewu_flutter/tewu/administrador_page.dart';
import 'package:tewu_flutter/tewu/inventario_page.dart';
import 'package:tewu_flutter/tewu/reportes_page.dart';
import 'package:tewu_flutter/tewu/ajustes_page.dart';

class HomeScreen extends StatefulWidget {
  final Usuario usuario;

  const HomeScreen({super.key, required this.usuario});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _posPages = <Widget>[
    VentasPage(),
    AdminPage(),
    InventarioPage(),
    ReportesPage(),
    AjustesPage(),
  ];

  void _logout() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color colorPrincipalOscuro = Color(0xFF2E3440);
    const Color colorFondoContenido = Color(0xFFF5F5F5);
    const Color colorAcento = Colors.cyan;
    const Color colorIconoInactivo = Colors.white70;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colorPrincipalOscuro,
        elevation: 0,
        title: const Text(
          'Tewu',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),

        // Ícono de usuario con popup
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(Icons.account_circle, color: Colors.white, size: 32),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (value) {
              if (value == 2) {
                _logout();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.usuario.nombreCompleto,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      widget.usuario.email,
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    const SizedBox(height: 5),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              /*const PopupMenuItem(
                value: 1,
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 20),
                    SizedBox(width: 8),
                    Text("Configuración"),
                  ],
                ),
              ),*/
              PopupMenuItem(
                value: 2,
                child: Row(
                  children: const [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 8),
                    Text("Cerrar sesión", style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),

      backgroundColor: colorFondoContenido,

      body: Row(
        children: <Widget>[
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            labelType: NavigationRailLabelType.all,
            backgroundColor: colorPrincipalOscuro,
            selectedIconTheme: const IconThemeData(color: colorAcento),
            selectedLabelTextStyle: const TextStyle(color: colorAcento),
            unselectedIconTheme: const IconThemeData(color: colorIconoInactivo),
            unselectedLabelTextStyle: const TextStyle(color: colorIconoInactivo),

            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.point_of_sale_outlined),
                selectedIcon: Icon(Icons.point_of_sale),
                label: Text("Ventas"),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.admin_panel_settings_outlined),
                selectedIcon: Icon(Icons.admin_panel_settings),
                label: Text("Admin"),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: Text("Inventario"),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart),
                label: Text("Reportes"),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: Text("Ajustes"),
              ),
            ],

            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: IconButton(
                    icon: const Icon(Icons.logout, color: Colors.redAccent),
                    tooltip: "Cerrar Sesión",
                    onPressed: _logout,
                  ),
                ),
              ),
            ),
          ),

          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24.0),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.03, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: _posPages[_selectedIndex],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
