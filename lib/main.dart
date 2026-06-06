import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/di/injector.dart';
import 'core/theme/app_theme.dart';
import 'features/game/presentation/viewmodels/game_viewmodel.dart';
import 'features/game/presentation/views/game_view.dart';

void main() {
  runApp(const NumberMagicApp());
}

/// Raíz de la app "Adivina el Número".
///
/// Inyección de dependencias manual vía el singleton [Injector] y gestión de
/// estado con `provider`. El [GameViewModel] se crea aquí (con su partida ya
/// iniciada) y se comparte con toda la pantalla del juego.
class NumberMagicApp extends StatelessWidget {
  const NumberMagicApp({super.key});

  @override
  Widget build(BuildContext context) {
    final injector = Injector.instance;

    return ChangeNotifierProvider<GameViewModel>.value(
      value: injector.gameViewModel,
      child: MaterialApp(
        title: 'Number Magic',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const GameView(),
      ),
    );
  }
}
