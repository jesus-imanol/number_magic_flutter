/// Resultado de comparar un intento con el número secreto.
///
/// Modela las tres posibilidades de la regla del juego sin depender del color
/// (cada caso tiene texto + ícono propios en la UI, por accesibilidad).
enum GuessHint {
  /// Estado inicial: aún no se ha hecho ningún intento.
  none,

  /// El intento está **muy por encima** del secreto (hay que bajar).
  tooHigh,

  /// El intento está **muy por debajo** del secreto (hay que subir).
  tooLow,

  /// El intento coincide exactamente con el secreto.
  correct,
}

/// Situación global de la partida (máquina de estados del juego).
enum GameStatus {
  /// La partida sigue en curso: quedan vidas y no se ha adivinado.
  playing,

  /// El jugador adivinó el número secreto.
  won,

  /// Se agotaron las vidas sin adivinar.
  lost,
}

/// Un intento ya evaluado: el número que entró el jugador y la pista resultante.
///
/// Inmutable (`const`). Alimenta el historial visible de la partida.
class GuessAttempt {
  /// Número ingresado por el jugador.
  final int value;

  /// Pista derivada al compararlo con el secreto.
  final GuessHint hint;

  const GuessAttempt({required this.value, required this.hint});
}
