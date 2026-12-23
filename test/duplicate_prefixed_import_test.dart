import 'package:codestyle_lints/src/rules/duplicate_prefixed_import.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(DuplicatePrefixedImportTest);
  });
}

@reflectiveTest
class DuplicatePrefixedImportTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = DuplicatePrefixedImport();
    super.setUp();
    enableRule();
  }

  Future<void> test_plain_and_prefixed() async {
    await assertMarked('''
import 'dart:async';
import 'dart:async' as [!async!];

Future<void>? a;
async.Future<void>? b;
''');
  }

  Future<void> test_single_or_two_prefixes() async {
    await assertMarked('''
import 'dart:async';
import 'dart:math' as math;
import 'dart:math' as other;

Future<void>? a;
final b = math.pi + other.pi;
''');
  }
}
