// Pruebas de la lógica del juego "Adivina el Número".
//
// Se prueba la regla pura ([SubmitGuessUseCase]) con un número secreto fijo, el
// [GameViewModel] (validación de entrada y arranque) y un par de pruebas de
// widget que verifican el arranque y el estado de los controles.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:number_magic/core/constants/game_config.dart';
import 'package:number_magic/features/game/data/datasources/random_number_datasource.dart';
import 'package:number_magic/features/game/data/repositories/secret_number_repository_impl.dart';
import 'package:number_magic/features/game/domain/entities/game_state.dart';
import 'package:number_magic/features/game/domain/entities/guess_attempt.dart';
import 'package:number_magic/features/game/domain/usecases/start_game_usecase.dart';
import 'package:number_magic/features/game/domain/usecases/submit_guess_usecase.dart';
import 'package:number_magic/features/game/presentation/viewmodels/game_viewmodel.dart';
import 'package:number_magic/features/game/presentation/views/game_view.dart';

GameState _playing(int secret) => GameState.initial(
      secretNumber: secret,
      minNumber: GameConfig.minNumber,
      maxNumber: GameConfig.maxNumber,
      maxLives: GameConfig.maxLives,
    );

GameViewModel _vm({required int seed}) {
  final repo = SecretNumberRepositoryImpl(RandomNumberDataSource(Random(seed)));
  return GameViewModel(
    startGameUseCase: StartGameUseCase(repo),
    submitGuessUseCase: const SubmitGuessUseCase(),
  );
}

void main() {
  const submit = SubmitGuessUseCase();

  group('SubmitGuessUseCase', () {
    test('acertar gana la partida sin descontar vida', () {
      final result = submit(_playing(42), 42);

      expect(result.status, GameStatus.won);
      expect(result.hasWon, isTrue);
      expect(result.livesRemaining, GameConfig.maxLives);
      expect(result.lastHint, GuessHint.correct);
    });

    test('un número mayor da pista "muy por encima" y resta una vida', () {
      final result = submit(_playing(42), 80);

      expect(result.lastHint, GuessHint.tooHigh);
      expect(result.livesRemaining, GameConfig.maxLives - 1);
      expect(result.status, GameStatus.playing);
    });

    test('un número menor da pista "muy por debajo" y resta una vida', () {
      final result = submit(_playing(42), 10);

      expect(result.lastHint, GuessHint.tooLow);
      expect(result.livesRemaining, GameConfig.maxLives - 1);
    });

    test('agotar las 10 vidas sin acertar pierde la partida', () {
      var state = _playing(42);
      for (var i = 0; i < GameConfig.maxLives; i++) {
        state = submit(state, 1); // siempre fallido (secreto = 42)
      }

      expect(state.livesRemaining, 0);
      expect(state.status, GameStatus.lost);
      expect(state.hasLost, isTrue);
      expect(state.history.length, GameConfig.maxLives);
    });

    test('una partida terminada no cambia con más intentos', () {
      final won = submit(_playing(42), 42);
      final after = submit(won, 10);

      expect(after.status, GameStatus.won);
      expect(after.livesRemaining, won.livesRemaining);
      expect(after.history.length, won.history.length);
    });
  });

  group('GameViewModel', () {
    test('arranca con una partida en curso y vidas al máximo', () {
      final vm = _vm(seed: 1);
      expect(vm.state.isPlaying, isTrue);
      expect(vm.state.livesRemaining, GameConfig.maxLives);
    });

    test('rechaza entradas no numéricas sin gastar vidas', () {
      final vm = _vm(seed: 1);
      final applied = vm.submitGuess('abc');

      expect(applied, isFalse);
      expect(vm.inputError, isNotNull);
      expect(vm.state.livesRemaining, GameConfig.maxLives);
    });

    test('rechaza números fuera de rango sin gastar vidas', () {
      final vm = _vm(seed: 1);
      expect(vm.submitGuess('999'), isFalse);
      expect(vm.inputError, isNotNull);
      expect(vm.state.livesRemaining, GameConfig.maxLives);
    });

    test('newGame reinicia vidas e historial', () {
      final vm = _vm(seed: 1);
      vm.submitGuess('${vm.state.secretNumber == 1 ? 2 : 1}'); // un fallo
      vm.newGame();

      expect(vm.state.livesRemaining, GameConfig.maxLives);
      expect(vm.state.history, isEmpty);
      expect(vm.state.isPlaying, isTrue);
    });
  });

  testWidgets('la UI arranca mostrando "?" con el campo habilitado',
      (tester) async {
    final vm = _vm(seed: 7);

    await tester.pumpWidget(
      ChangeNotifierProvider<GameViewModel>.value(
        value: vm,
        child: const MaterialApp(home: GameView()),
      ),
    );
    // Deja que terminen las animaciones de entrada escalonadas (FadeIn programa
    // timers con delay); así no quedan timers pendientes al cerrar el test.
    await tester.pumpAndSettle();

    expect(find.text('Adivina el Número'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isTrue);
  });
}
