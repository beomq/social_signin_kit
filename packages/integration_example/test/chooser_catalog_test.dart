import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:social_signin_kit/social_signin_kit.dart';

void main() {
  test('the selector uses the Dart purpose for every provider', () {
    final file = File('../../landing/logo-catalog.json');
    final rows = jsonDecode(file.readAsStringSync()) as List;
    expect(
      rows.map((row) => row['id']),
      unorderedEquals(Social.values.map((provider) => provider.name)),
    );
    for (final row in rows) {
      final provider = Social.values.byName(row['id'] as String);
      expect(
        row['purpose'],
        socialLoginProviderData(provider).purpose.name,
        reason: provider.name,
      );
    }
  });
}
