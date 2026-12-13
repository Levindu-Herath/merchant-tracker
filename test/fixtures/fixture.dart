import 'dart:convert';
import 'dart:io';

/// Raw text of `test/fixtures/<path>`. `flutter test` runs from the package
/// root, so the relative path resolves there.
String fixture(String path) => File('test/fixtures/$path').readAsStringSync();

/// `test/fixtures/<path>` decoded as a JSON object.
Map<String, dynamic> fixtureJson(String path) =>
    jsonDecode(fixture(path)) as Map<String, dynamic>;
