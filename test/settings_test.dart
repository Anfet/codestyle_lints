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

  group('enabledRules', () {
    test('reads the enable list of the codestyle_lints section next to the disable list', () {
      const source = '''
codestyle_lints:
  disable: [avoid_debug_print]
  enable:
    - avoid_raw_color
''';
      expect(enabledRules(source), {'avoid_raw_color'});
      expect(disabledRules(source), {'avoid_debug_print'});
    });

    test('a missing file, a missing key, broken yaml and a value that is not a list enable nothing', () {
      expect(enabledRules(null), isEmpty);
      expect(enabledRules('codestyle_lints:\n  disable: [avoid_raw_color]\n'), isEmpty);
      expect(enabledRules('codestyle_lints: [unclosed'), isEmpty);
      expect(enabledRules('codestyle_lints:\n  enable: avoid_raw_color\n'), isEmpty);
    });
  });

  group('importBoundaries', () {
    test('reads every key of an entry, strings and lists alike', () {
      const source = '''
codestyle_lints:
  disable: [avoid_debug_print]
  import_boundaries:
    - name: bloc-data
      from: [lib/ui/**/bloc/**, lib/ui/**/*_bloc.dart]
      except: lib/ui/config/**
      deny: lib/data/**
      allow: [lib/data/**/mock/**]
      hint: Try a domain interactor.
    - name: minimal
      from: lib/domain/**
      deny: package:cloud_firestore/**
''';
      final boundaries = importBoundaries(source);
      expect(boundaries.map((boundary) => boundary.name), ['bloc-data', 'minimal']);
      final first = boundaries.first;
      expect(first.from, ['lib/ui/**/bloc/**', 'lib/ui/**/*_bloc.dart']);
      expect(first.except, ['lib/ui/config/**']);
      expect(first.deny, ['lib/data/**']);
      expect(first.allow, ['lib/data/**/mock/**']);
      expect(first.hint, 'Try a domain interactor.');
      final second = boundaries.last;
      expect(second.from, ['lib/domain/**']);
      expect(second.except, isEmpty);
      expect(second.allow, isEmpty);
      expect(second.hint, isNull);
    });

    test('a map does not change the disable list, and the disable list does not change the map', () {
      const source = 'codestyle_lints:\n  disable: [a]\n  import_boundaries:\n    - {name: n, from: x, deny: y}\n';
      expect(disabledRules(source), {'a'});
      expect(importBoundaries(source), hasLength(1));
      expect(disabledRules('codestyle_lints:\n  import_boundaries: [unclosed'), isEmpty);
      expect(importBoundaries('codestyle_lints:\n  disable: [a]\n'), isEmpty);
    });

    test('missing file, missing key, broken yaml and a value that is not a list give no entries', () {
      expect(importBoundaries(null), isEmpty);
      expect(importBoundaries('include: package:flutter_lints/flutter.yaml\n'), isEmpty);
      expect(importBoundaries('codestyle_lints:\n  disable: [a]\n'), isEmpty);
      expect(importBoundaries('codestyle_lints: [unclosed'), isEmpty);
      expect(importBoundaries('codestyle_lints:\n  import_boundaries: lib/data/**\n'), isEmpty);
    });

    test('an entry without name, from or deny is skipped and the others stay', () {
      const source = '''
codestyle_lints:
  import_boundaries:
    - {from: x, deny: y}
    - {name: n, deny: y}
    - {name: n, from: x}
    - {name: ok, from: x, deny: y}
''';
      expect(importBoundaries(source).map((boundary) => boundary.name), ['ok']);
    });

    test('an entry with a value of the wrong type is skipped and the others stay', () {
      const source = '''
codestyle_lints:
  import_boundaries:
    - not an entry
    - {name: 1, from: x, deny: y}
    - {name: n, from: 2, deny: y}
    - {name: n, from: [x, 3], deny: y}
    - {name: n, from: x, deny: y, allow: 4}
    - {name: n, from: x, deny: y, except: {a: b}}
    - {name: n, from: x, deny: y, hint: [a]}
    - {name: ok, from: x, deny: y}
''';
      expect(importBoundaries(source).map((boundary) => boundary.name), ['ok']);
    });
  });

  group('routerBypassSettings', () {
    test('reads the three fields of the section', () {
      const source = '''
codestyle_lints:
  avoid_router_bypass:
    allow: [lib/routing/**, lib/ui/config/**]
    allow_in_dialog_builder: true
    hint: Use router.pop().
''';
      final settings = routerBypassSettings(source);
      expect(settings.allow, ['lib/routing/**', 'lib/ui/config/**']);
      expect(settings.allowInDialogBuilder, isTrue);
      expect(settings.hint, 'Use router.pop().');
    });

    test('a section with only a hint takes the defaults for the other fields', () {
      final settings = routerBypassSettings('codestyle_lints:\n  avoid_router_bypass:\n    hint: h\n');
      expect(settings.allow, isEmpty);
      expect(settings.allowInDialogBuilder, isFalse);
      expect(settings.hint, 'h');
    });

    test('a missing file, missing key, other keys and broken yaml give the defaults', () {
      for (final source in [
        null,
        'include: package:flutter_lints/flutter.yaml\n',
        'codestyle_lints:\n  disable: [avoid_router_bypass]\n',
        'codestyle_lints: [unclosed',
      ]) {
        _expectDefaults(routerBypassSettings(source));
      }
    });

    test('an empty key and a value that is not a map give the defaults', () {
      _expectDefaults(routerBypassSettings('codestyle_lints:\n  avoid_router_bypass:\n'));
      _expectDefaults(routerBypassSettings('codestyle_lints:\n  avoid_router_bypass: true\n'));
      _expectDefaults(routerBypassSettings('codestyle_lints:\n  avoid_router_bypass: [a]\n'));
    });

    test('a field of the wrong type is ignored and the others stay', () {
      const source = '''
codestyle_lints:
  avoid_router_bypass:
    allow: lib/routing/**
    allow_in_dialog_builder: "yes"
    hint: 5
''';
      final settings = routerBypassSettings(source);
      expect(settings.allow, isEmpty);
      expect(settings.allowInDialogBuilder, isFalse);
      expect(settings.hint, isNull);
      expect(routerBypassSettings('codestyle_lints:\n  avoid_router_bypass:\n    allow: [a, 1]\n    hint: h\n').allow, isEmpty);
      expect(routerBypassSettings('codestyle_lints:\n  avoid_router_bypass:\n    allow: [a]\n    hint: 5\n').allow, ['a']);
    });

    test('the section does not change the disable list', () {
      const source = 'codestyle_lints:\n  disable: [x]\n  avoid_router_bypass:\n    hint: h\n';
      expect(disabledRules(source), {'x'});
    });
  });

  group('uiHandleWidgets', () {
    test('reads the widgets of the ui_handles section next to the enable list', () {
      const source = '''
codestyle_lints:
  enable: [missing_widget_key]
  ui_handles:
    widgets: [AppButton, AppIconButton]
''';
      expect(uiHandleWidgets(source), {'AppButton', 'AppIconButton'});
      expect(enabledRules(source), {'missing_widget_key'});
    });

    test('a missing section, broken yaml and widgets that are not a list of strings yield no names', () {
      expect(uiHandleWidgets(null), isEmpty);
      expect(uiHandleWidgets('codestyle_lints:\n  enable: [missing_widget_key]\n'), isEmpty);
      expect(uiHandleWidgets('codestyle_lints: [unclosed'), isEmpty);
      expect(uiHandleWidgets('codestyle_lints:\n  ui_handles: [AppButton]\n'), isEmpty);
      expect(uiHandleWidgets('codestyle_lints:\n  ui_handles:\n    widgets: AppButton\n'), isEmpty);
      expect(uiHandleWidgets('codestyle_lints:\n  ui_handles:\n    widgets: [AppButton, 1]\n'), isEmpty);
    });
  });
}

void _expectDefaults(RouterBypassSettings settings) {
  expect(settings.allow, isEmpty);
  expect(settings.allowInDialogBuilder, isFalse);
  expect(settings.hint, isNull);
}
