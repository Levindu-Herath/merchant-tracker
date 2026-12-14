import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// A response the Postman mock can be asked to return instead of real data.
///
/// Debug builds only: it lets a demo show the session-expired, error and
/// empty states on demand.
enum SimulatedResponse {
  /// Normal responses.
  none('None'),

  /// Every request gets the saved 401 example.
  unauthorized('401'),

  /// Every request gets the saved 500 example.
  serverError('500'),

  /// The orders list returns its saved empty example.
  empty('Empty');

  const SimulatedResponse(this.label);

  /// Short label for the drawer.
  final String label;
}

/// Holds the chosen [SimulatedResponse]. Kept in memory, so a restart
/// always goes back to [SimulatedResponse.none].
class MockResponseSettings extends ValueNotifier<SimulatedResponse> {
  /// Starts with normal responses.
  MockResponseSettings() : super(SimulatedResponse.none);
}

/// Carries [MockResponseSettings] down the widget tree for the debug
/// drawer entry.
///
/// A plain holder because Provider refuses to provide a [Listenable]
/// itself: it would not rebuild dependents when the value changes. The
/// drawer listens to [settings] with a ValueListenableBuilder instead.
class MockResponseScope {
  /// Wraps [settings]; null when the switch is not available (release).
  const MockResponseScope(this.settings);

  /// The switch, or null.
  final MockResponseSettings? settings;
}

/// Adds the Postman mock headers that pick a saved example.
///
/// `x-mock-response-code` picks the 401 or 500 example. The empty example
/// only exists on the orders list, so it is picked by name there and other
/// requests are left alone. Added to Dio only when [kDebugMode] is true.
class MockResponseInterceptor extends Interceptor {
  /// Reads the current choice from [settings] on every request.
  MockResponseInterceptor(this.settings);

  /// The setting the drawer changes.
  final ValueListenable<SimulatedResponse> settings;

  /// Header that picks a saved example by status code.
  static const codeHeader = 'x-mock-response-code';

  /// Header that picks a saved example by name.
  static const nameHeader = 'x-mock-response-name';

  /// Name of the empty orders-list example written by `build_postman.ts`.
  static const emptyExampleName = '200 - empty list';

  /// Path of the orders list, the only endpoint with an empty example.
  static const ordersListPath = '/v1/orders';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    switch (settings.value) {
      case SimulatedResponse.none:
        break;
      case SimulatedResponse.unauthorized:
        options.headers[codeHeader] = '401';
      case SimulatedResponse.serverError:
        options.headers[codeHeader] = '500';
      case SimulatedResponse.empty:
        if (options.uri.path == ordersListPath) {
          options.headers[nameHeader] = emptyExampleName;
        }
    }
    handler.next(options);
  }
}
