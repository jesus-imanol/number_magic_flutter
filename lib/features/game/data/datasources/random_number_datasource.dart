import 'dart:math';

/// Fuente de datos local que produce números pseudoaleatorios.
///
/// Envuelve [Random] de `dart:math`. Aislarlo aquí permite inyectar un
/// generador con semilla fija en pruebas (partidas reproducibles) sin tocar el
/// resto de la app.
class RandomNumberDataSource {
  final Random _random;

  /// Usa el generador por defecto del sistema. Para pruebas deterministas,
  /// inyecta `Random(semilla)`.
  RandomNumberDataSource([Random? random]) : _random = random ?? Random();

  /// Devuelve un entero aleatorio en el rango `[min, max]` (ambos inclusive).
  ///
  /// `nextInt(n)` entrega `0..n-1`; al sumar [min] y abarcar `max - min + 1`
  /// valores, el rango cubre ambos extremos.
  int nextInRange(int min, int max) {
    final span = max - min + 1;
    return min + _random.nextInt(span);
  }
}
