# codestyle_lints

Analyzer plugin with project code style rules for Dart and Flutter projects. It reports code style points that the
built-in lints do not cover. The plugin lives in its own repository and is not shipped with any other package.

## Enabling

A project adds the plugin to its root `analysis_options.yaml` with one `plugins:` record that points at this repository:

```yaml
plugins:
  codestyle_lints:
    git:
      url: https://github.com/Anfet/codestyle_lints.git
      ref: v0.1.0
```

The target record uses the tag `v0.1.0`. Until that tag is published, use `ref: master` in its place.

The project's `pubspec.yaml` needs no change: the plugin is fetched by the analyzer from the record, and the project
does not depend on it. Restart the Dart analysis server after adding the record or changing `ref`.

All rules are warnings and are active as soon as the record is present. Diagnostics are shown in the IDE and by
`dart analyze`; as of Flutter 3.44, `flutter analyze` does not report plugin diagnostics.

### Disabling a rule for a project

A rule is switched off for the whole project with a key in the project's root `analysis_options.yaml`:

```yaml
codestyle_lints:
  disable:
    - avoid_context_kit_alias
```

The plugin reads this key itself. The file is read on every analysis run, so a change takes effect after the next
analysis. Only the root `analysis_options.yaml` of the package is read: `include:` files are not followed, and a
rule named in another file is not disabled. A missing key, broken YAML or a `disable` value that is not a list
disables nothing; unknown names are ignored.

The key is shared by all rules of this plugin; new rules read their switches from the same key.

To disable a rule in one place only, use `// ignore: avoid_context_kit_alias` on the line above, or
`// ignore_for_file: avoid_context_kit_alias` at the top of the file.

## Rules

| Rule | Reports | Quick fix |
| --- | --- | --- |
| `avoid_context_kit_alias` | A local variable whose initializer is `context.kit`, where `context` is a `BuildContext` and `kit` is a getter of an extension on `BuildContext`. The diagnostic sits on the variable name. | — |
| `avoid_debug_print` | A call of Flutter's `debugPrint` (`package:flutter`, imported directly or through a prefix). The diagnostic sits on the name `debugPrint` in the call. | — |
| `avoid_dto_in_interactor_api` | A type annotation of a public member of a public class or mixin whose name ends with `Interactor`, when the annotation names a type whose name ends with `Dto`. The diagnostic sits on the annotation and names the DTO and the interactor. | — |
| `specify_row_column_axes` | A creation of Flutter's `Row` or `Column` (`package:flutter`) that does not pass `mainAxisSize` or `crossAxisAlignment` by name. The diagnostic sits on the class name and names the missing arguments. | — |

`avoid_context_kit_alias` does not report a member read through `kit` (`context.kit.textSecondary`), a `kit` getter of
another type (`controller.kit`), a class field, or an access that is not stored in a local variable.

`avoid_debug_print` reports each call of Flutter's `debugPrint`, so a project writes through its logger (for example the `Logging`
mixin). It does not report:

- a method named `debugPrint` of a class, a local function, a parameter, or a `debugPrint` of another package;
- an assignment to `debugPrint` or a read of it without a call (`final previous = debugPrint;`, `onLog: debugPrint`);
- `print`, which is reported by `avoid_print` of `flutter_lints`; `debugPrintStack` and `debugPrintThrottled` are not reported.

A tool that reads its own output from the device log may use `debugPrint` with the switch on the line above and the reason
next to it:

```dart
// The agent test runner reads these lines from the device log.
// ignore: avoid_debug_print
debugPrint('AGENT_TEST $id step=$step');
```

`avoid_dto_in_interactor_api` covers the public API of an interactor: a method, static method, operator, getter, setter,
public field and public constructor parameter, including `@override` members. It looks at the explicit annotation, so
`Future<XDto>`, `Stream<List<XDto>>`, `XDto?`, `void Function(XDto)` and `(XDto, int)` are reported, once per annotation.
It does not report:

- a private member, a private class (`_XInteractor`) or a class whose name does not end with `Interactor`;
- an inferred type (`final current = XDto();`), a local variable, a body expression or an extension;
- a name that only looks like a DTO: `XDTO`, `Dtos`, `DtoFactory`.

The names are matched by suffix and case: `Interactor` for the class, `Dto` for the type. Other suffixes are not
configurable.

`specify_row_column_axes` reports a `Column(children: [...])` without both arguments, and also a call with only one of
them missing (the diagnostic names that one). It reports `const Row(...)` and `widgets.Row(...)` with an import prefix the
same way. The correction names the missing arguments with the values Flutter uses by default (`MainAxisSize.max`,
`CrossAxisAlignment.center`), so adding them keeps the layout. There is one diagnostic per call. It does not report:

- a `Row` or `Column` that passes both arguments; each call is checked on its own, so a parent with no arguments is still
  reported when its child has them;
- `pw.Row` and `pw.Column` of `package:pdf`, a `Row` or `Column` declared in another library, or `Flex` and `Wrap`.

The rule is switched off with `codestyle_lints: disable: [specify_row_column_axes]`.

Rule text is fixed: the message and the correction are checked by the `consumer` CI job.

## Adding a rule

1. Add `lib/src/rules/<rule_name>.dart` with an `AnalysisRule` subclass and a `LintCode` of the same name.
   Use `DiagnosticSeverity.WARNING`.
2. Register it in `lib/main.dart` with `registry.registerWarningRule(...)`.
3. Add positive and negative tests to `test/`, based on `test/rule_test_base.dart`. Add a stub to that base only when
   the rule inspects a new declaration.
4. Read a project switch from `isRuleDisabled(context, name)` in `lib/src/settings.dart`, and check the rule is
   listed under `codestyle_lints: disable:`.
5. Add a line to the `consumer` job of `.github/workflows/ci.yml` that checks the new diagnostic.

## Development

Requires Dart 3.11 or newer. The `plugin` CI job runs the commands below on Dart 3.13.7; the `consumer` job runs
Flutter 3.47.9 with a consumer project that enables this checkout through the `plugins:` record.

```sh
dart pub get
dart analyze
dart test
```
