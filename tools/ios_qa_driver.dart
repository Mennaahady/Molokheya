import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
  onScreenshot:
      (String name, List<int> bytes, [Map<String, Object?>? arguments]) async {
        if (!RegExp(r'^[a-z0-9_]+$').hasMatch(name)) return false;
        final folder = Directory('build/qa-evidence');
        await folder.create(recursive: true);
        await File('${folder.path}/$name.png').writeAsBytes(bytes);
        return true;
      },
);
