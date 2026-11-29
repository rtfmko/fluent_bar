import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

const double _tolerance = 0.005;

class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final ComparisonResult result = await GoldenFileComparator.compareLists(imageBytes, await getGoldenBytes(golden));
    if (result.passed || result.diffPercent <= _tolerance) {
      result.dispose();
      return true;
    }
    final String error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

Future<void> _loadFont(String family, List<File> files) async {
  for (final File file in files) {
    if (file.existsSync()) continue;
    throw StateError('Golden tests need the font file ${file.path} (family $family). Run them through fvm so that FLUTTER_ROOT points at the Flutter SDK, after fvm flutter pub get.');
  }
  final FontLoader loader = FontLoader(family);
  for (final File file in files) {
    final Uint8List bytes = await file.readAsBytes();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

String _flutterRoot() {
  final String? fromEnv = Platform.environment['FLUTTER_ROOT'];
  if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
  final Directory fvm = Directory('.fvm/flutter_sdk');
  if (fvm.existsSync()) return fvm.resolveSymbolicLinksSync();
  throw StateError('FLUTTER_ROOT is not set and .fvm/flutter_sdk does not exist.');
}

File _cupertinoIconsFont() {
  final File config = File('.dart_tool/package_config.json');
  if (!config.existsSync()) throw StateError('.dart_tool/package_config.json is missing; run fvm flutter pub get.');
  final Map<String, dynamic> json = jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;
  final List<dynamic> packages = json['packages'] as List<dynamic>;
  final Map<String, dynamic> package = packages.cast<Map<String, dynamic>>().firstWhere((Map<String, dynamic> p) => p['name'] == 'cupertino_icons');
  final String rootUri = package['rootUri'] as String;
  final Uri root = config.absolute.uri.resolve(rootUri.endsWith('/') ? rootUri : '$rootUri/');
  return File.fromUri(root.resolve('assets/CupertinoIcons.ttf'));
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetsApp.debugAllowBannerOverride = false;
  LeakTesting.enable();
  LeakTesting.settings = LeakTesting.settings.withIgnored(createdByTestHelpers: true);

  final String fonts = '${_flutterRoot()}/bin/cache/artifacts/material_fonts';
  await _loadFont('Roboto', <File>[
    for (final String weight in <String>['light', 'regular', 'medium', 'bold']) File('$fonts/roboto-$weight.ttf'),
  ]);
  await _loadFont('MaterialIcons', <File>[File('$fonts/materialicons-regular.otf')]);
  await _loadFont('packages/cupertino_icons/CupertinoIcons', <File>[_cupertinoIconsFont()]);

  final GoldenFileComparator current = goldenFileComparator;
  if (current is LocalFileComparator) {
    goldenFileComparator = _TolerantComparator(Uri.parse('${current.basedir}golden_test.dart'));
  }
  await testMain();
}
