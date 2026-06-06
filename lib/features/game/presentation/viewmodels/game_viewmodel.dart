import 'package:flutter/foundation.dart';

import '../../domain/entities/game_state.dart';
import '../../domain/usecases/start_game_usecase.dart';
import '../../domain/usecases/submit_guess_usecase.dart';

/// ViewModel del juego (MVVM).
///
/// Es el dueño de la **gestión de estados**: mantiene el [GameState] actual y
/// el error de validación de la entrada, y expone una API mínima a la vista
/// (`submitGuess`, `newGame`). La vista sólo observa y dispara acciones; toda
/// la regla del juego vive en los casos de uso.
class GameViewModel extends ChangeNotifier {
  final StartGameUseCase startGameUseCase;
  final SubmitGuessUseCase submitGuessUseCase;

  GameViewModel({
    required this.startGameUseCase,
    required this.submitGuessUseCase,
  }) {
    // Al levantar la app se genera automáticamente la primera partida.
    _state = startGameUseCase();
  }

  late GameState _state;
  String? _inputError;

  /// Estado actual de la partida (sólo lectura para la vista).
  GameState get state => _state;

  /// Mensaje de validación de la entrada (no numérica, vacía o fuera de rango),
  /// o `null` si la última entrada fue válida.
  String? get inputError => _inputError;

  /// Procesa el texto crudo del campo de entrada como un intento.
  ///
  /// Valida primero (no bloquea la partida por escribir mal): si la entrada no
  /// es un entero del rango, fija [inputError] y devuelve `false` sin gastar
  /// vidas. Si es válida, delega en el caso de uso y avanza el estado.
  ///
  /// Devuelve `true` cuando el intento se aplicó (la vista limpia el campo).
  bool submitGuess(String raw) {
    // Si la partida ya terminó, los controles deberían estar bloqueados; aun
    // así, lo ignoramos defensivamente.
    if (_state.isOver) return false;

    final text = raw.trim();
    if (text.isEmpty) {
      return _failValidation('Escribe un número para intentarlo.');
    }

    final guess = int.tryParse(text);
    if (guess == null) {
      return _failValidation('Ingresa solo números enteros.');
    }

    if (guess < _state.minNumber || guess > _state.maxNumber) {
      return _failValidation(
        'El número debe estar entre ${_state.minNumber} y ${_state.maxNumber}.',
      );
    }

    // Entrada válida: limpiamos el error y avanzamos el estado del juego.
    _inputError = null;
    _state = submitGuessUseCase(_state, guess);
    notifyListeners();
    return true;
  }

  /// Reinicia el juego: genera un número secreto nuevo y restablece vidas,
  /// historial y feedback.
  void newGame() {
    _state = startGameUseCase();
    _inputError = null;
    notifyListeners();
  }

  /// Limpia el error de validación (p. ej. cuando el usuario vuelve a escribir).
  void clearInputError() {
    if (_inputError == null) return;
    _inputError = null;
    notifyListeners();
  }

  bool _failValidation(String message) {
    _inputError = message;
    notifyListeners();
    return false;
  }
}
