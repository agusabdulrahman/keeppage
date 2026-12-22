import 'dart:async';

import 'package:pustakadrive/pages/splash_page.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SplashPage.soundEnabled = false;
  await testMain();
}
