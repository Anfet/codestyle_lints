# Changelog

## Unreleased

### Analyzer plugin

- `avoid_router_bypass` warning for navigation around the project router: a navigation method of `NavigatorState` or
  `Navigator`, of `GoRouter`, or of the go_router extension on `BuildContext`. The rule is enabled by the project's
  `codestyle_lints: avoid_router_bypass:` section (`allow` file globs, `allow_in_dialog_builder`, `hint`) and reports
  nothing without it. State reads (`Navigator.of`, `canPop`, `GoRouter.of(context).state`), a project router class and
  `goBranch` are not reported.
- `import_boundaries` warning for an `import` that the project's `codestyle_lints: import_boundaries:` map forbids (a new
  subsection of the `codestyle_lints` key next to `disable`). An entry lists `from`, `deny`, and optionally `except`,
  `allow` and `hint`; a `package:` import of the package itself and a relative import of the same file give the same
  diagnostic. Without a map the rule reports nothing, and an entry that is malformed is skipped.
- `avoid_debug_print` warning for a call of Flutter's `debugPrint`; the correction suggests the project logger. A method
  of a class, a local name, a parameter, a `debugPrint` of another package and a read without a call are not reported.
- `avoid_dto_in_interactor_api` warning for a DTO in the explicit type annotations of the public API of an interactor
  (a class or mixin whose name ends with `Interactor`). The rule reports `Future<XDto>`, lists, nullable and function
  types, and records; a private member, an inferred type and a body expression are not reported.
- `specify_row_column_axes` warning for a Flutter `Row` or `Column` without the `mainAxisSize` or `crossAxisAlignment`
  argument. The correction names the Flutter default values, so the layout stays the same.

## 0.1.0

### Analyzer plugin

- Initial release in its own repository. The package was moved from `flutter_commons` (`dev`, `db372be`, folder
  `codestyle_lints`) with its rules, tests and settings unchanged; the history stays in `flutter_commons`.
- `avoid_context_kit_alias` warning for a local variable initialized with `context.kit`. A project enables the plugin with
  a `plugins:` git record in its root `analysis_options.yaml` and switches the rule off with `codestyle_lints: disable:`.
