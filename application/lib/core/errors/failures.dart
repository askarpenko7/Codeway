abstract class Failure {
  const Failure([this.message = '']);
  final String message;
}

class ProcessingFailure extends Failure {
  const ProcessingFailure([super.message]);
}

class StorageFailure extends Failure {
  const StorageFailure([super.message]);
}
