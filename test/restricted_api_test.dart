import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/restricted_api.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(RestrictedApiTest);
  });
}

const _entries = '''
codestyle_lints:
  restricted_api:
    - name: [Checkbox, Switch]
      library: flutter
      hint: Try AppCheckbox.
    - name: Colors.red
    - name: EdgeInsets.fromLTRB
    - name: uikit
    - name: extension<Theme>
    - name: Banned
      library: other
    - name: ElevatedButton
      from: lib/other/**
    - name: TextButton
      except: lib/**
''';

@reflectiveTest
class RestrictedApiTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = RestrictedApiRule();
    super.setUp();
    _writeOptions(_entries);
    newFile('$testPackageLibPath/kit.dart', '''
Object get uikit => 0;

class Theme {}

class Data {
  T? extension<T>() => null;
}

class Banned {}
''');
  }

  void _writeOptions(String settings) => newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + settings);

  Future<void> test_listed_apis() async {
    await assertMarked('''
import 'package:flutter/material.dart';

import 'kit.dart';

/// Not a use: [Checkbox].
Object build(Data data) => [
  [!Checkbox!](value: true, onChanged: null),
  [!Switch!](value: true, onChanged: null),
  Colors.[!red!],
  Colors.black,
  const EdgeInsets.[!fromLTRB!](1, 2, 3, 4),
  [!uikit!],
  data.[!extension!]<Theme>(),
  data.extension<int>(),
];
''');
  }

  Future<void> test_other_library_file_or_local() async {
    await assertNoDiagnostics('''
import 'package:flutter/material.dart';

import 'kit.dart' show Banned;

Object build(int uikit) => [ElevatedButton(onPressed: null, child: null), TextButton(onPressed: null, child: null), Banned(), uikit];
''');
  }

  Future<void> test_hint() async {
    await assertDiagnostics(
      '''
import 'package:flutter/material.dart';

Checkbox? box;
''',
      [
        lint(41, 8, messageContainsAll: ["'Checkbox'"], correctionContains: 'Try AppCheckbox.'),
      ],
    );
  }

  Future<void> test_without_settings() async {
    _writeOptions('');
    await assertNoDiagnostics('''
import 'package:flutter/material.dart';

Checkbox? box;
''');
  }
}
