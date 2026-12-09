import 'dart:async';

import 'support/test_support.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  useFixedClock();
  await testMain();
}
