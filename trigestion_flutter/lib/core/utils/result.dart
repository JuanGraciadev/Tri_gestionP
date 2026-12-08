import '../errors/failures.dart';

/// Clase para manejar resultados de operaciones que pueden fallar
class Result<T> {
  final T? data;
  final Failure? failure;

  const Result._({this.data, this.failure});

  factory Result.success(T data) => Result._(data: data);
  factory Result.error(Failure failure) => Result._(failure: failure);

  bool get isSuccess => data != null && failure == null;
  bool get isError => failure != null;

  /// Ejecuta una función si el resultado es exitoso
  Result<R> map<R>(R Function(T data) mapper) {
    if (isSuccess) {
      try {
        return Result.success(mapper(data as T));
      } catch (e) {
        return Result.error(
          ServerFailure(message: 'Error al mapear resultado: $e'),
        );
      }
    }
    return Result.error(failure!);
  }

  /// Ejecuta una función asíncrona si el resultado es exitoso
  Future<Result<R>> asyncMap<R>(Future<R> Function(T data) mapper) async {
    if (isSuccess) {
      try {
        final result = await mapper(data as T);
        return Result.success(result);
      } catch (e) {
        return Result.error(
          ServerFailure(message: 'Error al mapear resultado: $e'),
        );
      }
    }
    return Result.error(failure!);
  }

  /// Ejecuta una función según el resultado
  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(Failure failure) onError,
  }) {
    if (isSuccess) {
      return onSuccess(data as T);
    } else {
      return onError(failure!);
    }
  }
}
