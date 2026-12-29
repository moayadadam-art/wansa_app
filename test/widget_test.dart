import 'package:flutter_test/flutter_test.dart';
import 'package:wansa_app/core/config/app_config.dart';

void main() {
  test('AppConfig has app name', () {
    expect(AppConfig.appName, 'ونسة');
  });
}
