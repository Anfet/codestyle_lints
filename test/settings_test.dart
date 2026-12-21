import 'package:codestyle_lints/src/settings.dart';
import 'package:test/test.dart';

void main() {
  group('disabledRules', () {
    test('reads the disable list of the codestyle_lints section', () {
      const source = '''
include: package:flutter_lints/flutter.yaml
codestyle_lints:
  disable:
    - avoid_context_kit_alias
''';
      expect(disabledRules(source), {'avoid_context_kit_alias'});
    });

    test('keeps the include of the other layers working in the same file', () {
      const source = '''
include:
  - package:flutter_commons/lints.yaml
codestyle_lints:
  disable:
    - avoid_context_kit_alias
    - some_other_rule
''';
      expect(disabledRules(source), {'avoid_context_kit_alias', 'some_other_rule'});
    });

    test('missing file, missing key and broken yaml disable nothing', () {
      expect(disabledRules(null), isEmpty);
      expect(disabledRules('include: package:flutter_lints/flutter.yaml\n'), isEmpty);
      expect(disabledRules('codestyle_lints: [unclosed'), isEmpty);
    });

    test('a disable value that is not a list disables nothing', () {
      expect(disabledRules('codestyle_lints:\n  disable: avoid_context_kit_alias\n'), isEmpty);
      expect(disabledRules('codestyle_lints: avoid_context_kit_alias\n'), isEmpty);
    });

    test('non-string items are skipped', () {
      expect(disabledRules('codestyle_lints:\n  disable:\n    - 42\n    - avoid_context_kit_alias\n'), {'avoid_context_kit_alias'});
    });
  });
}
