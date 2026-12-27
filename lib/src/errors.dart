part of '../belatuk_rethinkdb.dart';

/// An error that the server returned for a query.
///
/// An error of the driver itself, such as a closed connection, is an
/// [RqlDriverError], which is not an [RqlError].
class RqlError implements Exception {
  /// The server's description of the error.
  String message;

  /// The query that failed.
  dynamic term;

  /// The server's backtrace: the path to the part of the query that failed.
  dynamic frames;

  /// Creates an error with its [message], the query [term] and the backtrace
  /// [frames].
  RqlError(this.message, this.term, this.frames);

  @override
  toString() => "$runtimeType\n\n$message\n\n$term\n\n$frames";
}

/// The server did not understand the message that the driver sent.
class RqlClientError extends RqlError {
  RqlClientError(super.message, super.term, super.frames);
}

/// The query is not valid, such as when a term has too few arguments or an
/// unknown option.
class RqlCompileError extends RqlError {
  RqlCompileError(super.message, super.term, super.frames);
}

/// The query is valid, but failed while it ran. Its subclasses tell why.
class RqlRuntimeError extends RqlError {
  RqlRuntimeError(super.message, super.term, super.frames);
}

/// An error of the driver, such as a failed login, a closed connection or a
/// value it cannot send.
class RqlDriverError implements Exception {
  /// What went wrong.
  String message;

  /// Creates an error with its [message].
  RqlDriverError(this.message);

  @override
  toString() => message;
}

/// An error in the server itself.
class ReqlInternalError extends RqlRuntimeError {
  ReqlInternalError(super.message, super.term, super.frames);
}

/// The query went over a limit of the server, such as the size of an array.
class ReqlResourceLimitError extends RqlRuntimeError {
  ReqlResourceLimitError(super.message, super.term, super.frames);
}

/// The query makes no sense for its data, such as adding a number to a string.
class ReqlQueryLogicError extends RqlRuntimeError {
  ReqlQueryLogicError(super.message, super.term, super.frames);
}

/// A value that the query needs does not exist, such as a missing field.
/// [RqlQuery.rqlDefault] can replace it.
class ReqlNonExistenceError extends RqlRuntimeError {
  ReqlNonExistenceError(super.message, super.term, super.frames);
}

/// The operation failed and changed nothing, such as creating a table that
/// exists or using one that is not ready.
class ReqlOpFailedError extends RqlRuntimeError {
  ReqlOpFailedError(super.message, super.term, super.frames);
}

/// The operation failed, but the server cannot tell whether it changed
/// anything.
class ReqlOpIndeterminateError extends RqlRuntimeError {
  ReqlOpIndeterminateError(super.message, super.term, super.frames);
}

/// The query threw the error itself, with [RethinkDb.error].
class ReqlUserError extends RqlRuntimeError {
  ReqlUserError(super.message, super.term, super.frames);
}

/// The user does not have the permission that the query needs.
class ReqlPermissionError extends RqlRuntimeError {
  ReqlPermissionError(super.message, super.term, super.frames);
}
