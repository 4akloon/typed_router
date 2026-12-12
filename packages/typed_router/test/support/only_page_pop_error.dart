import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// The error debug reports when a navigator removes the router's only page.
final Matcher onlyPagePopError = isA<FlutterError>().having(
  (error) => error.message,
  'message',
  contains('removed its only page'),
);
