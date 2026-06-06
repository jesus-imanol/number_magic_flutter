import 'guess_attempt.dart';

/// Estado completo e inmutable de una partida de "Adivina el Número".
///
/// Es la **fuente única de verdad** del juego: el número secreto, las vidas
/// restantes, la última pista, el intento previo, el historial y el estado de
/// fin de partida. Al ser inmutable, cada jugada produce un estado nuevo vía
/// [copyWith]; nunca se muta en el lugar, lo que hace la gestión de estados
/// predecible y fácil de testear.
class GameState {
  /// Número que el jugador debe adivinar. Permanece oculto en la UI mientras
  /// la partida está en curso.
  final int secretNumber;

  /// Cota inferior del rango (inclusive).
  final int minNumber;

  /// Cota superior del rango (inclusive).
  final int maxNumber;

  /// Vidas con las que inicia la partida (límite estricto).
  final int maxLives;

  /// Vidas que quedan. Llega a 0 ⇒ partida perdida.
  final int livesRemaining;

  /// Situación global de la partida.
  final GameStatus status;

  /// Pista del último intento (o [GuessHint.none] si aún no hay intentos).
  final GuessHint lastHint;

  /// Último número probado por el jugador, o `null` si aún no probó ninguno.
  final int? lastGuess;

  /// Historial de intentos en orden cronológico (el más reciente al final).
  final List<GuessAttempt> history;

  const GameState({
    required this.secretNumber,
    required this.minNumber,
    required this.maxNumber,
    required this.maxLives,
    required this.livesRemaining,
    required this.status,
    required this.lastHint,
    required this.lastGuess,
    required this.history,
  });

  /// Crea el estado inicial de una partida nueva: vidas al máximo, sin intentos
  /// y en curso. El [secretNumber] ya viene resuelto por la capa de datos.
  factory GameState.initial({
    required int secretNumber,
    required int minNumber,
    required int maxNumber,
    required int maxLives,
  }) {
    return GameState(
      secretNumber: secretNumber,
      minNumber: minNumber,
      maxNumber: maxNumber,
      maxLives: maxLives,
      livesRemaining: maxLives,
      status: GameStatus.playing,
      lastHint: GuessHint.none,
      lastGuess: null,
      history: const [],
    );
  }

  /// `true` si la partida sigue aceptando intentos.
  bool get isPlaying => status == GameStatus.playing;

  /// `true` si la partida terminó (ganada o perdida): los controles se bloquean.
  bool get isOver => status != GameStatus.playing;

  /// `true` si el jugador ganó.
  bool get hasWon => status == GameStatus.won;

  /// `true` si el jugador perdió por quedarse sin vidas.
  bool get hasLost => status == GameStatus.lost;

  /// Cantidad de intentos ya realizados.
  int get attemptsUsed => history.length;

  /// Devuelve una copia del estado reemplazando sólo los campos indicados.
  GameState copyWith({
    int? secretNumber,
    int? minNumber,
    int? maxNumber,
    int? maxLives,
    int? livesRemaining,
    GameStatus? status,
    GuessHint? lastHint,
    int? lastGuess,
    List<GuessAttempt>? history,
  }) {
    return GameState(
      secretNumber: secretNumber ?? this.secretNumber,
      minNumber: minNumber ?? this.minNumber,
      maxNumber: maxNumber ?? this.maxNumber,
      maxLives: maxLives ?? this.maxLives,
      livesRemaining: livesRemaining ?? this.livesRemaining,
      status: status ?? this.status,
      lastHint: lastHint ?? this.lastHint,
      lastGuess: lastGuess ?? this.lastGuess,
      history: history ?? this.history,
    );
  }
}
