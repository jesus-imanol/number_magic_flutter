import '../entities/game_state.dart';
import '../entities/guess_attempt.dart';

/// Caso de uso: evaluar un intento contra el número secreto.
///
/// Es **lógica pura y determinista**: recibe el estado actual y un número, y
/// devuelve el estado siguiente sin efectos secundarios. Aquí vive la regla del
/// juego, separada de la UI para poder probarla de forma aislada.
///
/// Reglas aplicadas:
/// - Si la partida ya terminó, devuelve el mismo estado (no se penaliza de más).
/// - Acierto ⇒ estado `won`, sin descontar vida.
/// - Fallo ⇒ se descuenta una vida y se entrega la pista (`tooHigh`/`tooLow`).
/// - Si tras el fallo las vidas llegan a 0 ⇒ estado `lost`.
class SubmitGuessUseCase {
  const SubmitGuessUseCase();

  /// Procesa [guess] sobre [state] y devuelve el nuevo [GameState].
  GameState call(GameState state, int guess) {
    // Guarda de seguridad: una partida terminada es inmutable.
    if (state.isOver) return state;

    // --- Acierto: gana sin perder vida. ---
    if (guess == state.secretNumber) {
      return state.copyWith(
        status: GameStatus.won,
        lastHint: GuessHint.correct,
        lastGuess: guess,
        history: [
          ...state.history,
          GuessAttempt(value: guess, hint: GuessHint.correct),
        ],
      );
    }

    // --- Fallo: pista + se descuenta una vida. ---
    final hint =
        guess > state.secretNumber ? GuessHint.tooHigh : GuessHint.tooLow;
    final livesLeft = state.livesRemaining - 1;
    final nextStatus = livesLeft <= 0 ? GameStatus.lost : GameStatus.playing;

    return state.copyWith(
      livesRemaining: livesLeft,
      status: nextStatus,
      lastHint: hint,
      lastGuess: guess,
      history: [
        ...state.history,
        GuessAttempt(value: guess, hint: hint),
      ],
    );
  }
}
