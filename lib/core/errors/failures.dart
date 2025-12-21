/// Base class for all failures in the app
abstract class Failure {
  final String message;
  const Failure(this.message);

  @override
  String toString() => message;
}

/// Database-related failures
class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

/// Import-related failures
class ImportFailure extends Failure {
  const ImportFailure(super.message);
}

/// File-related failures
class FileFailure extends Failure {
  const FileFailure(super.message);
}

/// Scheduler-related failures
class SchedulerFailure extends Failure {
  const SchedulerFailure(super.message);
}
