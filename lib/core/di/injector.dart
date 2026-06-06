// ---- Game ----
import '../../features/game/data/datasources/random_number_datasource.dart';
import '../../features/game/data/repositories/secret_number_repository_impl.dart';
import '../../features/game/domain/repositories/secret_number_repository.dart';
import '../../features/game/domain/usecases/start_game_usecase.dart';
import '../../features/game/domain/usecases/submit_guess_usecase.dart';
import '../../features/game/presentation/viewmodels/game_viewmodel.dart';

/// Contenedor de inyección de dependencias (Service Locator).
///
/// Resuelve toda la gráfica de dependencias de la app siguiendo la dirección de
/// Clean Architecture: datasource → repository → usecases → viewmodel. Todo es
/// perezoso (`late final`): cada dependencia se construye una sola vez, la
/// primera vez que se accede.
class Injector {
  /// Instancia singleton del inyector.
  static final Injector instance = Injector._internal();

  /// Constructor privado: impide crear instancias fuera de la clase.
  Injector._internal();

  // ======================= Game =======================

  /// Fuente de datos: generador pseudoaleatorio local.
  late final RandomNumberDataSource randomNumberDataSource =
      RandomNumberDataSource();

  /// Repositorio que entrega el número secreto.
  late final SecretNumberRepository secretNumberRepository =
      SecretNumberRepositoryImpl(randomNumberDataSource);

  /// Caso de uso: iniciar/reiniciar partida.
  late final StartGameUseCase startGameUseCase =
      StartGameUseCase(secretNumberRepository);

  /// Caso de uso: evaluar un intento (lógica pura del juego).
  late final SubmitGuessUseCase submitGuessUseCase = const SubmitGuessUseCase();

  /// ViewModel del juego: instancia única que provee el estado a la vista.
  late final GameViewModel gameViewModel = GameViewModel(
    startGameUseCase: startGameUseCase,
    submitGuessUseCase: submitGuessUseCase,
  );
}
