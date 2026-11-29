import 'package:fluent_bar/src/internal.dart';

/// Runs user code under protection and reports what it throws to the registered error handlers.
class FluentBarErrorHandler {
  FluentBarErrorHandler._();

  /// The single instance.
  static final FluentBarErrorHandler instance = FluentBarErrorHandler._();

  /// Reports an error to the handlers (`FluentBar.addErrorHandler`) and prints it in debug builds.
  ///
  /// With no handler registered, an error (not a warning) goes to [FlutterError.reportError]
  /// instead, in release builds too, so it is never lost.
  ///
  /// Never throws. A ready [FluentBarException] is passed on as is, with its own type and
  /// severity; [type] and [severity] are ignored for it.
  void handle(Object error, FluentBarErrorType type, [StackTrace? stackTrace, FluentBarErrorSeverity? severity, String? debugContext]) {
    final FluentBarException exception = error is FluentBarException
        ? error
        : FluentBarException(error: error, stackTrace: stackTrace ?? StackTrace.current, type: type, severity: severity ?? FluentBarErrorSeverity.error);

    final FluentBarManager manager = FluentBarManager.instance;
    if (!manager.hasErrorHandlers && !exception.severity.isWarning) {
      FlutterError.reportError(FlutterErrorDetails(exception: exception, stack: exception.stackTrace, library: 'fluent_bar', context: ErrorDescription(debugContext ?? exception.type.displayName)));
      return;
    }

    manager.notifyErrors(exception, exception.stackTrace);

    if (kDebugMode) _print(exception, debugContext, manager.config);
  }

  /// Whether a report is being printed: one caused by the filter or the logger itself goes to `debugPrint`.
  bool _isPrinting = false;

  void _print(FluentBarException exception, String? debugContext, FluentBarConfig config) {
    if (_isPrinting) {
      _write(exception, debugContext);
      return;
    }

    _isPrinting = true;
    try {
      _write(exception, debugContext, filter: config.debugLogFilter, logger: config.debugLogger);
    } finally {
      _isPrinting = false;
    }
  }

  /// Prints [exception] unless [filter] keeps it out, through [logger] when there is one. Both are user code: a throw of either is
  /// printed with `debugPrint` and not reported again, which could loop.
  void _write(FluentBarException exception, String? debugContext, {bool Function(FluentBarException error)? filter, void Function(String line)? logger}) {
    if (filter != null) {
      try {
        if (!filter(exception)) return;
      } catch (filterError) {
        debugPrint('[FluentBar] debugLogFilter threw: $filterError');
      }
    }

    final bool isWarning = exception.severity.isWarning;
    final String icon = isWarning ? '🟡' : '🔴';
    final String levelName = isWarning ? 'WARNING' : 'ERROR';

    final String typeName = exception.type.displayName.toUpperCase();
    final String title = debugContext != null ? '$typeName -> $debugContext' : typeName;

    void write(String line) {
      if (logger != null) {
        try {
          logger(line);
          return;
        } catch (loggerError) {
          debugPrint('[FluentBar] debugLogger threw: $loggerError');
        }
      }
      debugPrint(line);
    }

    write('┌─────────────────────────────────────────────────────────');
    write('$icon [FluentBar] $title [$levelName]');
    write('│ Message: ${exception.error}');
    write('├─────────────────────────────────────────────────────────');
    write('${exception.stackTrace}');
    write('└─────────────────────────────────────────────────────────');
  }

  /// Returns the result of [overrideCall]; if it throws, reports the error and returns [fallbackCall].
  ///
  /// [fallbackCall] is not guarded: it is our own fallback path, and its failure must be visible.
  T executeSafe<T>({required T Function() overrideCall, required T Function() fallbackCall, required FluentBarErrorType type, required String debugContext, FluentBarErrorSeverity? errorSeverity}) {
    try {
      return overrideCall();
    } catch (e, st) {
      handle(e, type, st, errorSeverity, debugContext);
      return fallbackCall();
    }
  }

  /// Awaits [overrideCall]; if it throws (synchronously or not), reports the error and returns
  /// [fallback]. The returned future never completes with an error.
  Future<T?> executeSafeAsync<T>({required FutureOr<T> Function() overrideCall, required FluentBarErrorType type, T? fallback, String? debugContext, FluentBarErrorSeverity? errorSeverity}) async {
    try {
      return await overrideCall();
    } catch (e, st) {
      handle(e, type, st, errorSeverity, debugContext);
      return fallback;
    }
  }
}
