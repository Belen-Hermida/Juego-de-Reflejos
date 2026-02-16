import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:juego_basededatos/juego.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa Supabase
  await Supabase.initialize(
    url: 'https://svrrsvfrtxckvqasmwpf.supabase.co',
    anonKey: 'sb_publishable_z8zMw_qwRoC-KZ6loYFk5g_-qXFN_mB',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Juego de Clicks',
      home: const Juego(),
    );
  }
}
