import 'package:flutter/material.dart';

void main() {
  runApp(const ControleFinanceiroApp());
}

/// App de controle financeiro pessoal: chama a Pluggy direto do aparelho, sem back-end.
class ControleFinanceiroApp extends StatelessWidget {
  const ControleFinanceiroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Controle Financeiro',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const Scaffold(
        body: Center(child: Text('Controle Financeiro')),
      ),
    );
  }
}
