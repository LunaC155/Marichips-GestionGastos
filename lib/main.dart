import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart'; // Importamos Google Fonts
import 'firebase_options.dart';

import 'screens/homepage_screen.dart'; // Importamos la nueva pantalla de inicio
import 'screens/login_screen.dart'; // Importamos la pantalla de login que creamos anteriormente

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MarichipsApp());
}

class MarichipsApp extends StatelessWidget {
  const MarichipsApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Definimos los colores de la marca extraídos del logo
    const Color greenPrimary = Color(0xFF66BB6A); // Verde lima vibrante
    const Color paleYellowSecondary = Color(0xFFFFF8E1); // Amarillo pálido cálido
    const Color backgroundBeige = Color(0xFFFFFBEE); // Beige muy claro

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Marichips App',
      theme: ThemeData(
        useMaterial3: true,
        // Configuración de la paleta de colores global (Tema)
        colorScheme: const ColorScheme(
          brightness: Brightness.light,
          primary: greenPrimary, // Color principal (Verde lima)
          onPrimary: Colors.white, // Texto sobre el color principal
          secondary: paleYellowSecondary, // Color secundario (Amarillo pálido)
          onSecondary: Colors.black87, // Texto sobre el color secundario
          surface: backgroundBeige, // Fondo general de la app
          onSurface: Colors.black87, // Texto principal de la app
          error: Colors.red, // Color para gastos y anulaciones
          onError: Colors.white,
        ),
        // Configuración de la tipografía global
        textTheme: GoogleFonts.robotoTextTheme(Theme.of(context).textTheme),
        scaffoldBackgroundColor: backgroundBeige, // Fondo de las pantallas
        // Configuración por defecto de las AppBars
        appBarTheme: const AppBarTheme(
          backgroundColor: greenPrimary,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        // Configuración por defecto de las Tarjetas
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
      ),
      // Verificamos si ya hay una sesión iniciada
      home: FirebaseAuth.instance.currentUser == null ? const LoginScreen() : const HomePageScreen(),
    );
  }
}