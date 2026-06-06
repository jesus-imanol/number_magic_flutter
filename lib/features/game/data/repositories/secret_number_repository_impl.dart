import '../../domain/repositories/secret_number_repository.dart';
import '../datasources/random_number_datasource.dart';

/// Implementación de [SecretNumberRepository] respaldada por un generador
/// pseudoaleatorio local ([RandomNumberDataSource]).
class SecretNumberRepositoryImpl implements SecretNumberRepository {
  final RandomNumberDataSource dataSource;

  const SecretNumberRepositoryImpl(this.dataSource);

  @override
  int generate({required int min, required int max}) {
    return dataSource.nextInRange(min, max);
  }
}
