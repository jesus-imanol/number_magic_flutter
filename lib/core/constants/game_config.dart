/// Configuración del juego "Adivina el Número" (fuente única de verdad de las
/// reglas). Centralizar estos valores evita números mágicos repartidos por la
/// lógica y la UI, y deja la dificultad ajustable desde un solo lugar.
class GameConfig {
  GameConfig._();

  /// Número más bajo que puede ser el secreto (inclusive).
  static const int minNumber = 1;

  /// Número más alto que puede ser el secreto (inclusive).
  static const int maxNumber = 100;

  /// Vidas (intentos) con las que arranca cada partida. Límite estricto.
  static const int maxLives = 10;
}
