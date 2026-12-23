# Changelog

## 0.2.0

- `restricted_api`: the APIs listed under `codestyle_lints: restricted_api:` are reported (info) in the files the entry
  names. Without the list the rule is silent.
- New warnings, on by default: `undisposed_controller` (a `State` creates a controller, focus node or notifier and never
  disposes it) and `copy_with_missing_field` (a `copyWith` does not pass a field to the copy).
- New advice, opt-in: `avoid_quiet_catch`, `avoid_single_child_flex`, `duplicate_prefixed_import`, `enum_suffix`,
  `event_public_constructor`, `event_without_to_string`, `gesture_without_feedback`, `prefer_callback_alias` and
  `prefer_flex_spacing`. `prefer_callback_alias` and `prefer_flex_spacing` have quick fixes.

## 0.1.1

- No rule of the plugin reports a file under `test/`, `integration_test/` or `test_driver/` any more. `codestyle_lints: ignore_tests: false` checks them again.

## 0.1.0

### Analyzer plugin

- `avoid_unhandled_unawaited` advice (info), off until the project lists it under `codestyle_lints: enable:`: a call of
  `unawaited` of `dart:async` (found by its element, also through a prefix or a re-export) whose future does not handle
  the error by `catchError`, `onError` or `then` with `onError:` is reported on the name `unawaited` with the advice to
  decide what happens to the error. `whenComplete` does not handle it. There is no quick fix, as `ignore()` would drop
  the error silently.
- `member_order` advice (info), off until the project lists it under `codestyle_lints: enable:`: the members of a widget
  (`StatelessWidget`, `StatefulWidget`, `State`) or a Bloc or Cubit (`BlocBase` of `package:bloc`) get a rank by the code
  style order, and the first member that stands below a higher rank is reported once per class with the expected order.
  Private `_buildXxx` and public `buildXxx` methods rank as composition methods, the `BlocWidgetState` hooks `onCreateBloc`
  and `onProvideBloc` as lifecycle. A handler right after a `buildXxx` method counts as that method. The order of the
  `buildXxx` methods among themselves, other classes and generated code are not checked.
- UI handle advice (info), each rule off until the project lists it under `codestyle_lints: enable:`:
  `missing_widget_key` for an interactive control of Flutter or `material_ui` without `key:` (buttons, `IconButton`,
  `FloatingActionButton`, text fields, `Checkbox`, `Switch`, `Radio`, and `ListTile`, `InkWell`, `GestureDetector` with
  `onTap` or `onLongPress`), `widget_key_format` for a `Key` or `ValueKey` literal that is not `snake_case` of two or more
  words (or whose prefix before an interpolation does not end with `_`), `index_widget_key` for a key that uses the
  `index` of an item builder of `ListView`, `GridView`, `PageView` or `SliverChildBuilderDelegate`,
  `icon_button_without_tooltip` for an `IconButton` without `tooltip:` (the `child` of a `Tooltip`, or of a `Semantics` with
  a `label`, is labeled by its parent and not reported). A repeated key is not checked. The new `codestyle_lints: ui_handles: widgets:` section lists the project's UI
  kit controls for `missing_widget_key`; the controls inside a listed class or its `State` are not reported. Generated code is not reported.
- `avoid_asset_path_string` advice (info), off until the project lists it under `codestyle_lints: enable:`: a string under
  `lib/` that starts with `assets/`, also an interpolated one, is reported with the advice to use the generated `Assets`
  class (FlutterGen). A plain literal that names a folder (no `.` in its last segment) and generated code are not reported.
- The advice rules treat a `.gen.dart` file as generated code, next to `.g.dart`, `.freezed.dart` and `GENERATED CODE`.
- `avoid_raw_color` advice (info), off until the project lists it under the new `codestyle_lints: enable:` key: a static
  member of `Colors` (of Flutter or of `material_ui`) other than `transparent`, and a `Color`, `Color.fromARGB` or `Color.fromRGBO` of `dart:ui` with number
  literals only, are reported with the advice to take a color of the UI kit. `CupertinoColors`, a color computed from a
  value and generated code are not reported.
- `avoid_router_bypass` accepts the calls in the body of a class annotated with `@codestyleRouter` (a bare identifier
  without arguments, also with an import prefix); the annotation is read by name, is not inherited by subclasses, and
  does not close `mixin`, `extension`, `enum` or top-level functions. Without the annotation the rule works as before.
- `avoid_router_bypass` with `allow_in_dialog_builder: true` also recognizes the modal-window functions of `material_ui`
  (`showDialog`, `showModalBottomSheet`...) and `cupertino_ui` (`showCupertinoDialog`, `showCupertinoModalPopup`), not only
  those of `package:flutter`; a project function of the same name is still reported.
- `avoid_silent_catch` warning for a `catch` clause whose exception parameter is named only with underscores (`_`, `__`) and
  whose block has no statement and no comment inside the braces; the diagnostic sits on the `catch` keyword and suggests
  logging the error or explaining it inside the block. A named parameter (`catch (e) {}`) is left to `empty_catches`, and a
  comment inside the braces or a statement clears the warning, while a comment above `catch` or after `}` does not. The rule
  has no quick fix, works as soon as the plugin is enabled, and `disable` switches it off.
- `avoid_on_prefixed_event` warning for a class whose name starts with `On` and an uppercase letter, when `BlocEvent` of
  `flutter_commons` is among its supertypes; the diagnostic sits on the class name and suggests naming the action itself.
  `OnInit` of `flutter_commons`, a class without `BlocEvent`, a `BlocEvent` of another package, and names such as `Online`
  or `Once` are not reported. The rule works as soon as the plugin is enabled; `disable` switches it off.
- `avoid_parent_relative_import` warning for an `import` or `export` under `lib/` whose URI goes through `..`, also the URI
  of a conditional import or export; the diagnostic sits on the URI string. The correction names the `package:` form of
  the target (the package name from `pubspec.yaml`), and the quick fix "Import with 'package:'" replaces the URI with it.
  A target outside `lib/` is reported without a fix; `part`, files outside `lib/` and URIs without `..` are not reported.
  The rule works as soon as the plugin is enabled; `disable` switches it off, and the README says it conflicts with
  `prefer_relative_imports`.
- `const_from_environment` warning for a call of `fromEnvironment` of `String`, `int` or `bool`, or of `hasEnvironment`
  of `bool` (`dart:core`), outside a constant context; the diagnostic sits on the constructor name. The quick fix "Add
  'const'" puts `const` before the call when its arguments are constants; another argument keeps the warning without a fix. A `const` call, a call in a constant context (a `const` variable or field, a `const` collection
  or constructor argument, a default value, an annotation) and a `fromEnvironment` of another class are not reported;
  `disable` switches the rule off.
- `avoid_unchecked_route_extra` warning for a read of go_router's `GoRouterState.extra` inside the `builder` or `pageBuilder`
  of a `GoRoute` that throws without the object: `state.extra!`, `state.extra as T` with a non-nullable `T`, and
  `require(state.extra)` of `flutter_commons`, also followed by `as T`. The diagnostic sits on the name `extra`. The rule
  works as soon as the plugin is enabled, with no settings; a `redirect` of the same route that tests `extra` with `is`
  accepts the reads, and `disable` switches the rule off. A cast to `dynamic` or to a nullable type, a read that passes the
  object on, and a read outside the builder are not reported; an ignore comment must carry the `codestyle_lints/` prefix.
- `avoid_router_bypass` warning for navigation around the project router: a navigation method of `NavigatorState` or
  `Navigator`, of `GoRouter`, or of the go_router extension on `BuildContext`. The rule works as soon as the plugin
  is enabled, with the correction "Navigate through the project router." and no exceptions (the project's own router file
  is reported too); the optional `codestyle_lints: avoid_router_bypass:` section adds `hint` and the exceptions (`allow`
  file globs, `allow_in_dialog_builder`), and `disable` switches the rule off. A global navigator key that navigates
  (`navigatorKey.currentState!.pop()`) is reported. State reads (`Navigator.of`, `canPop`, `GoRouter.of(context).state`), a project router class and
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
- `prefer_edge_insets_symmetric_or_only` advice (info), off until the project lists it under `codestyle_lints: enable:`: an
  `EdgeInsets.fromLTRB` of Flutter with four sides is reported on its name with the shorthand that the sides allow (`zero`,
  `all`, `symmetric` or `only`). The quick fix replaces the creation and keeps `const` (dropped before `zero`); `EdgeInsetsDirectional`,
  `EdgeInsets.fromViewPadding` and generated code are not reported.

## 0.1.0

### Analyzer plugin

- Initial release in its own repository. The package was moved from `flutter_commons` (`dev`, `db372be`, folder
  `codestyle_lints`) with its rules, tests and settings unchanged; the history stays in `flutter_commons`.
- `avoid_context_kit_alias` warning for a local variable initialized with `context.kit`. A project enables the plugin with
  a `plugins:` git record in its root `analysis_options.yaml` and switches the rule off with `codestyle_lints: disable:`.
