import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'homepage_screen.dart'; // Importamos la pantalla principal a la que iremos tras loguearnos

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _cargando = false;

  Future<void> _iniciarSesion() async {
    // Validamos que los campos no estén vacíos
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor ingresa correo y contraseña'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _cargando = true);
    
    try {
      // Intento de conexión con Firebase
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      
      // Si el login es exitoso, navegamos al Panel Principal (borrando el historial de navegación para que no puedan volver atrás con el botón del celular)
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomePageScreen()));
      }
    } on FirebaseAuthException catch (e) {
      // Manejo de errores amigable
      String mensaje = 'Error al iniciar sesión';
      if (e.code == 'user-not-found') {
        mensaje = 'No se encontró un usuario con ese correo.';
      } else if (e.code == 'wrong-password') {
        mensaje = 'Contraseña incorrecta.';
      } else if (e.code == 'invalid-email') {
        mensaje = 'El formato del correo no es válido.';
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface, // Usamos el beige de fondo de tu marca
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 1. EL LOGO DE LA MARCA
              // Como ya lo agregaste en pubspec.yaml para el ícono, podemos usarlo aquí
              Container(
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  // Si por alguna razón borraste la imagen, esto evitará que la app colapse mostrando un ícono de respaldo
                  child: Image.asset(
                    'assets/logo.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Icon(Icons.fastfood, size: 100, color: Theme.of(context).colorScheme.primary),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              
              // 2. TEXTO DE BIENVENIDA
              Text(
                'Acceso Administrativo', 
                style: TextStyle(
                  fontSize: 24, 
                  fontWeight: FontWeight.bold, 
                  color: Theme.of(context).colorScheme.onSecondary // Gris oscuro
                )
              ),
              const SizedBox(height: 8),
              const Text(
                'Ingresa tus credenciales para continuar',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 40),
              
              // 3. CAMPOS DE TEXTO
              TextField(
                controller: _emailController, 
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Correo Electrónico', 
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), 
                  prefixIcon: Icon(Icons.email, color: Theme.of(context).colorScheme.primary),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                  ),
                )
              ),
              const SizedBox(height: 20),
              
              TextField(
                controller: _passwordController, 
                obscureText: true, 
                decoration: InputDecoration(
                  labelText: 'Contraseña', 
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), 
                  prefixIcon: Icon(Icons.lock, color: Theme.of(context).colorScheme.primary),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                  ),
                )
              ),
              const SizedBox(height: 40),
              
              // 4. BOTÓN DE INICIO DE SESIÓN
              SizedBox(
                height: 55,
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary, // Verde Lima de tu marca
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 3,
                  ),
                  onPressed: _cargando ? null : _iniciarSesion,
                  child: _cargando 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text('INICIAR SESIÓN', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}