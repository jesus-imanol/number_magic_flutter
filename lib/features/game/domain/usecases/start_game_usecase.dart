import '../../../../core/constants/game_config.dart';
import '../entities/game_state.dart';
import '../repositories/secret_number_repository.dart';

/// Caso de uso: iniciar (o reiniciar) una partida.
///
/// Pide al repositorio un número secreto dentro del rango configurado y
/// devuelve el [GameState] inicial: vidas al máximo, sin intentos y en curso.
class StartGameUseCase {
  final SecretNumberRepository repository;

  const StartGameUseCase(this.repository);

  /// Genera una partida nueva lista para jugar.
  GameState call() {
    final secret = repository.generate(
      min: GameConfig.minNumber,
      max: GameConfig.maxNumber,
    );
    return GameState.initial(
      secretNumber: secret,
      minNumber: GameConfig.minNumber,
      maxNumber: GameConfig.maxNumber,
      maxLives: GameConfig.maxLives,
    );
  }
}
