/// Contrato de dominio para obtener el número secreto de una partida.
///
/// El dominio no conoce *cómo* se genera el número (azar local, semilla, un
/// servicio remoto…): sólo declara que necesita uno dentro de un rango. La
/// implementación concreta vive en la capa de datos.
abstract class SecretNumberRepository {
  /// Genera un número secreto en el rango `[min, max]` (ambos inclusive).
  int generate({required int min, required int max});
}
