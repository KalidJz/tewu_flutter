import 'package:flutter/material.dart';
import 'home_screen.dart'; // Importamos la pantalla principal
import 'package:tewu_flutter/api_service.dart'; // Importa el servicio de API

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controladores para el formulario de LOGIN (de la pantalla principal)
  final TextEditingController _usuarioController = TextEditingController(); 
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false; // Estado de carga para LOGIN

  // --- Función de LOGIN actualizada para usar API ---
  void _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() { _isLoading = true; });

      String usuarioIngresado = _usuarioController.text;
      String passIngresado = _passwordController.text;
      final apiService = ApiService();
      final Usuario? usuarioLogeado = await apiService.login(usuarioIngresado, passIngresado);


      setState(() { _isLoading = false; });
      
      if (!mounted) return; // Asegurarse de que el widget todavía está en pantalla
      
      if (usuarioLogeado != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => HomeScreen(usuario: usuarioLogeado)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Usuario o contraseña incorrectos.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  // --- Función para MOSTRAR EL DIÁLOGO DE REGISTRO ---
  void _showRegisterDialog() {
    // --- CAMBIO: Renombrar controladores del DIÁLOGO ---
    final _registerFormKey = GlobalKey<FormState>();
    final _dialogCodUsuarioController = TextEditingController(); // Renombrado
    final _dialogNombreController = TextEditingController();     // Renombrado
    final _dialogEmailController = TextEditingController();      // Renombrado
    final _dialogPasswordController = TextEditingController();   // Renombrado
    final _dialogConfirmPasswordController = TextEditingController(); // Renombrado
    
    int? _selectedRolId;
    final Map<String, int> _roles = {'Administrador': 1, 'Cajero': 2};
    bool _dialogIsLoading = false;
    bool _dialogObscurePassword = true;

    showDialog(
      context: context,
      barrierDismissible: false, 
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {

            // --- Lógica de registro (ahora dentro del diálogo) ---
            void _register() async {
              if (_registerFormKey.currentState!.validate()) {
                // --- CAMBIO: Usar controladores renombrados ---
                if (_dialogPasswordController.text != _dialogConfirmPasswordController.text) { 
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Las contraseñas no coinciden.'), backgroundColor: Colors.redAccent),
                  );
                  return;
                }

                setDialogState(() { _dialogIsLoading = true; });

                final apiService = ApiService();
                // --- CAMBIO: Usar controladores renombrados en la llamada ---
                final bool exito = await apiService.register(
                  codUsuario: _dialogCodUsuarioController.text, 
                  nombre: _dialogNombreController.text,
                  email: _dialogEmailController.text,
                  contrasena: _dialogPasswordController.text, 
                  rol: _selectedRolId!,
                );

                setDialogState(() { _dialogIsLoading = false; });

                if (!context.mounted) return; // Verificar si el contexto aún es válido

                if (exito) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('¡Usuario registrado con éxito!'), backgroundColor: Colors.green),
                  );
                  Navigator.of(context).pop(); // Cerrar el diálogo
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Error al registrar. El usuario o email ya existe.'), backgroundColor: Colors.redAccent),
                  );
                }
              }
            }
            // --- Fin de la lógica de registro ---

            return AlertDialog(
              backgroundColor: const Color(0xFF2E3440), 
              title: const Text('Crear Nueva Cuenta', style: TextStyle(color: Colors.white)),
              content: SingleChildScrollView(
                child: Form(
                  key: _registerFormKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // --- CAMBIO: Usar controladores renombrados en los TextFormField ---
                      TextFormField(
                        controller: _dialogCodUsuarioController, // Renombrado
                        style: const TextStyle(color: Colors.white),
                        decoration: _buildInputDecoration(
                          labelText: 'Código de Usuario',
                          hintText: 'ej. juanperez',
                          prefixIcon: Icons.person_outline,
                        ),
                        validator: (val) => val!.isEmpty ? 'Campo requerido' : null,
                      ),
                      const SizedBox(height: 16.0),
                      TextFormField(
                        controller: _dialogNombreController, // Renombrado
                        style: const TextStyle(color: Colors.white),
                        decoration: _buildInputDecoration(
                          labelText: 'Nombre Completo',
                          hintText: 'Juan Pérez',
                          prefixIcon: Icons.badge_outlined,
                        ),
                        validator: (val) => val!.isEmpty ? 'Campo requerido' : null,
                      ),
                      const SizedBox(height: 16.0),
                      TextFormField(
                        controller: _dialogEmailController, // Renombrado
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(color: Colors.white),
                        decoration: _buildInputDecoration(
                          labelText: 'Email',
                          hintText: 'juan@correo.com',
                          prefixIcon: Icons.email_outlined,
                        ),
                        validator: (val) => !(val ?? "").contains('@') ? 'Email no válido' : null,
                      ),
                      const SizedBox(height: 16.0),
                      DropdownButtonFormField<int>(
                        value: _selectedRolId,
                        hint: const Text('Seleccionar Rol', style: TextStyle(color: Colors.white70)),
                        dropdownColor: const Color(0xFF2E3440),
                        style: const TextStyle(color: Colors.white),
                        decoration: _buildInputDecoration(
                          prefixIcon: Icons.work_outline, 
                          labelText: '', hintText: ''
                        ),
                        items: _roles.entries.map((entry) {
                          return DropdownMenuItem<int>(
                            value: entry.value,
                            child: Text(entry.key),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setDialogState(() { _selectedRolId = value; });
                        },
                        validator: (val) => val == null ? 'Seleccione un rol' : null,
                      ),
                      const SizedBox(height: 16.0),
                      TextFormField(
                        controller: _dialogPasswordController, // Renombrado
                        obscureText: _dialogObscurePassword,
                        style: const TextStyle(color: Colors.white),
                        decoration: _buildInputDecoration(
                          labelText: 'Contraseña',
                          hintText: '********',
                          prefixIcon: Icons.lock_outline,
                          suffixIcon: IconButton(
                            icon: Icon(_dialogObscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                            onPressed: () => setDialogState(() => _dialogObscurePassword = !_dialogObscurePassword),
                          )
                        ),
                        validator: (val) => (val?.length ?? 0) < 6 ? 'Mínimo 6 caracteres' : null,
                      ),
                      const SizedBox(height: 16.0),
                      TextFormField(
                        controller: _dialogConfirmPasswordController, // Renombrado
                        obscureText: _dialogObscurePassword,
                        style: const TextStyle(color: Colors.white),
                        decoration: _buildInputDecoration(
                          labelText: 'Confirmar Contraseña',
                          hintText: '********',
                          prefixIcon: Icons.lock_outline,
                        ),
                        validator: (val) => (val?.length ?? 0) < 6 ? 'Mínimo 6 caracteres' : null,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar', style: TextStyle(color: Colors.white70)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan,
                    foregroundColor: const Color(0xFF2E3440),
                  ),
                  onPressed: _dialogIsLoading ? null : _register,
                  child: _dialogIsLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white))
                      : const Text('Registrarse'),
                ),
              ],
            );
          },
        );
      },
    );
  }
  // --- FIN DE LA FUNCIÓN DE DIÁLOGO ---


  @override
  void dispose() {
    // Asegurarse de que se limpian los controladores de la PANTALLA DE LOGIN
    _usuarioController.dispose();
    _passwordController.dispose(); 
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color colorPrincipalOscuro = Color(0xFF2E3440);
    const Color colorAcento = Colors.cyan;

    return Scaffold(
      backgroundColor: colorPrincipalOscuro,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.storefront,
                    size: 80.0,
                    color: colorAcento,
                  ),
                  const SizedBox(height: 16.0),
                  const Text(
                    'Bienvenido a Tewu',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  const Text(
                    'Punto de Venta',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16.0,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 40.0),
                  // Asegurarse de que el TextFormField de LOGIN usa el controlador correcto
                  TextFormField(
                    controller: _usuarioController, 
                    keyboardType: TextInputType.text,
                    style: const TextStyle(color: Colors.white),
                    decoration: _buildInputDecoration(
                      labelText: 'Usuario',
                      hintText: 'tu_codigo_de_usuario',
                      prefixIcon: Icons.person_outline,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor, ingresa tu usuario';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16.0),
                  // Asegurarse de que el TextFormField de LOGIN usa el controlador correcto
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    style: const TextStyle(color: Colors.white),
                    decoration: _buildInputDecoration(
                      labelText: 'Contraseña',
                      hintText: '********',
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor, ingresa tu contraseña';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32.0),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorAcento,
                      foregroundColor: colorPrincipalOscuro,
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    onPressed: _isLoading ? null : _login,
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(color: colorPrincipalOscuro),
                          )
                        : const Text(
                            'Ingresar',
                            style: TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(height: 24.0),
                  TextButton(
                    onPressed: _showRegisterDialog, // Llama al diálogo
                    child: Text(
                      '¿No tienes cuenta? Regístrate aquí',
                      style: TextStyle(color: colorAcento.withOpacity(0.8)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // (Widget auxiliar sin cambios)
  InputDecoration _buildInputDecoration({
    required String labelText,
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: Icon(prefixIcon, color: Colors.white70),
      suffixIcon: suffixIcon,
      labelStyle: const TextStyle(color: Colors.white70),
      hintStyle: const TextStyle(color: Colors.white38),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Colors.white38),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Colors.cyan, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Colors.redAccent, width: 2),
      ),
    );
  }
}

