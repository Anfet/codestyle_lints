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
      ref: v0.2.0
```

`ref` names a release tag; `ref: dev` follows the development branch.

The project's `pubspec.yaml` needs no change: the plugin is fetched by the analyzer from the record, and the project
does not depend on it. Restart the Dart analysis server after adding the record or changing `ref`.

Warning rules are active as soon as the record is present, except `import_boundaries`, which needs a project
setting and reports nothing until the project writes its map. Advice (info) rules report nothing until the project
switches them on: see "Enabling an advice rule". Diagnostics are shown in the IDE and by
`dart analyze`; as of Flutter 3.44, `flutter analyze` does not report plugin diagnostics.

### Enabling an advice rule

An advice rule is an info diagnostic. It does not fail `dart analyze` and runs only when the project lists it in its root
`analysis_options.yaml`:

```yaml
codestyle_lints:
  enable:
    - avoid_raw_color
```

The key is read the same way as `disable` below. The advice rules are `avoid_asset_path_string`, `avoid_quiet_catch`,
`avoid_raw_color`, `avoid_single_child_flex`, `avoid_unhandled_unawaited`, `duplicate_prefixed_import`, `enum_suffix`,
`event_public_constructor`, `event_without_to_string`, `gesture_without_feedback`, `member_order`, `prefer_callback_alias`,
`prefer_edge_insets_symmetric_or_only`, `prefer_flex_spacing` and the UI handle rules `missing_widget_key`, `widget_key_format`,
`index_widget_key` and `icon_button_without_tooltip` (see "UI handles").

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

The key is shared by all rules of this plugin; new rules read their switches from the same key. A rule that needs project
settings reads them from a subsection of the same key named after the rule: see `import_boundaries` and
`avoid_router_bypass` below. The UI handle rules share one subsection, `ui_handles`.

To disable a rule in one place only, use `// ignore: avoid_context_kit_alias` on the line above, or
`// ignore_for_file: avoid_context_kit_alias` at the top of the file.

### Tests are not checked

No rule of the plugin, warning or advice, reports a file under `test/`, `integration_test/` or `test_driver/` of the
package. A project checks them with:

```yaml
codestyle_lints:
  ignore_tests: false
```

## Rules

| Rule | Reports | Quick fix |
| --- | --- | --- |
| `avoid_asset_path_string` | Advice, opt-in. A string literal under `lib/` whose value, or the text before the first interpolation, starts with `assets/`; a plain literal that names a folder is not reported. The diagnostic sits on the literal. | — |
| `avoid_context_kit_alias` | A local variable whose initializer is `context.kit`, where `context` is a `BuildContext` and `kit` is a getter of an extension on `BuildContext`. The diagnostic sits on the variable name. | — |
| `avoid_debug_print` | A call of Flutter's `debugPrint` (`package:flutter`, imported directly or through a prefix). The diagnostic sits on the name `debugPrint` in the call. | — |
| `avoid_dto_in_interactor_api` | A type annotation of a public member of a public class or mixin whose name ends with `Interactor`, when the annotation names a type whose name ends with `Dto`. The diagnostic sits on the annotation and names the DTO and the interactor. | — |
| `avoid_on_prefixed_event` | A class whose name starts with `On` and an uppercase letter and that has `BlocEvent` of `flutter_commons` among its supertypes. The diagnostic sits on the class name. `OnInit` of `flutter_commons` is not reported. | — |
| `avoid_parent_relative_import` | An `import` or `export` under `lib/` whose URI goes through `..`, also the URI of a conditional import or export. The diagnostic sits on the URI string and gives the `package:` form of the target as its correction when the target is under `lib/`. | Replaces the URI with the `package:` form |
| `avoid_quiet_catch` | Advice, opt-in. A `catch` with statements that neither reads the error, throws, logs, nor has a comment. The diagnostic sits on the `catch` keyword. A clause of a specific type (`on FormatException catch (_)`) is not reported. | — |
| `avoid_raw_color` | Advice, opt-in. A static member of `Colors` (`package:flutter` or `package:material_ui`) other than `transparent`, and a `Color`, `Color.fromARGB` or `Color.fromRGBO` of `dart:ui` whose arguments are all number literals. The diagnostic sits on `Colors.<name>` or on the creation. | — |
| `avoid_router_bypass` | A navigation call that goes around the project router: a navigation method of `NavigatorState` or `Navigator`, of `GoRouter`, or of the go_router extension on `BuildContext` (`context.go`, `context.pop`). The diagnostic sits on the method name and shows the project's `hint`, or `Navigate through the project router.` without one. The rule works without the `avoid_router_bypass` section. | — |
| `avoid_silent_catch` | A `catch` clause whose exception parameter is named only with underscores (`_`, `__`), with a block that has no statement and no comment inside its braces. The diagnostic sits on the `catch` keyword. An empty `catch (e) {}` is left to `empty_catches` of `flutter_lints`. | — |
| `avoid_single_child_flex` | Advice, opt-in. A `Row` or `Column` whose `children` list holds one widget. `Expanded`, `Flexible`, `Spacer` and collection elements (`if`, `for`, spread) are not reported. | — |
| `avoid_unchecked_route_extra` | A read of `extra` of go_router's `GoRouterState` inside the `builder` or `pageBuilder` of a `GoRoute` that throws when the object is missing: `state.extra!`, `state.extra as T` with a non-nullable `T`, and `require(state.extra)` of `flutter_commons`, also followed by `as T`. The diagnostic sits on the name `extra`. The rule works without settings; a `redirect` of the same route that tests `extra` with `is` accepts the reads. | — |
| `avoid_unhandled_unawaited` | Advice, opt-in. A call of `unawaited` of `dart:async` whose argument does not handle the error: a future that is not a call of `catchError`, `onError` or `then` with `onError:`. The diagnostic sits on the name `unawaited`. | — |
| `const_from_environment` | A call of `String.fromEnvironment`, `int.fromEnvironment`, `bool.fromEnvironment` or `bool.hasEnvironment` (`dart:core`) that is not `const` and not in a constant context. The diagnostic sits on the constructor name. The quick fix adds `const` before the call when its arguments are constants. | Adds `const` |
| `copy_with_missing_field` | A `copyWith` that does not pass an optional constructor parameter which holds a field, so the copy takes the default. Derived fields, fields assigned after the creation and the `key` of a widget are not reported. The diagnostic sits on the name `copyWith`. | — |
| `duplicate_prefixed_import` | Advice, opt-in. An `import ... as x` of a library that the file also imports without a prefix. The diagnostic sits on the prefix. | — |
| `enum_suffix` | Advice, opt-in. An enum whose name does not end with `Enum`. | — |
| `event_public_constructor` | Advice, opt-in. A concrete event that extends or implements another `BlocEvent` class of the project and has a public constructor, also the implicit one. | — |
| `event_without_to_string` | Advice, opt-in. A concrete `BlocEvent` with a field, when no class or mixin below `Object` declares `toString`. | — |
| `gesture_without_feedback` | Advice, opt-in. `onTap` of a `GestureDetector` whose handler neither calls `Feedback.forTap` nor is wrapped with `Feedback.wrapForTap`; see "gesture_without_feedback". | — |
| `icon_button_without_tooltip` | Advice, opt-in. A creation of `IconButton` (`package:flutter` or `package:material_ui`, any constructor) without `tooltip:`. The diagnostic sits on the class name. | — |
| `index_widget_key` | Advice, opt-in. A `Key`, `ValueKey` or `ObjectKey` whose value uses the `index` of an item builder of `ListView`, `GridView`, `PageView` or `SliverChildBuilderDelegate`. The diagnostic sits on the key creation. | — |
| `member_order` | Advice, opt-in. The first member of a widget, a `State` or a Bloc that stands below a member of a later rank in the code style order. The diagnostic sits on the member name, once per class. | — |
| `missing_widget_key` | Advice, opt-in. A creation without `key:` of an interactive control of `package:flutter` or `package:material_ui`, or of a project class listed under `ui_handles: widgets:`. The diagnostic sits on the class name and names it. | — |
| `prefer_callback_alias` | Advice, opt-in. `void Function()` and `Future<void> Function()`, also nullable, in a library that imports Flutter; a `typedef` is not reported. | Writes `VoidCallback` or `AsyncCallback` and imports it when needed |
| `prefer_edge_insets_symmetric_or_only` | Advice, opt-in. A creation of `EdgeInsets.fromLTRB` of `package:flutter` with four positional sides. The diagnostic sits on the name `fromLTRB`, and the correction is the shorthand that the sides allow: `zero`, `all`, `symmetric` or `only`. | Replaces the creation with that shorthand; `const` is kept, except before `zero`. |
| `import_boundaries` | An `import` whose target the project's `codestyle_lints: import_boundaries:` map forbids for the importing file. The diagnostic sits on the URI string and names the boundary and the map's hint. Without a map the rule reports nothing. | — |
| `prefer_flex_spacing` | Advice, opt-in. A `Row` or `Column` with one and the same gap (`SizedBox`, `HSpacer`, `VSpacer`) between all neighbours. Not reported with `spacing:` or a `space*` main axis alignment. The diagnostic sits on the class name. | Removes the gaps and adds `spacing:` |
| `restricted_api` | Advice, on once the project writes its list. A use of an API that `codestyle_lints: restricted_api:` forbids for the file; see "restricted_api". | — |
| `specify_row_column_axes` | A creation of Flutter's `Row` or `Column` (`package:flutter`) that does not pass `mainAxisSize` or `crossAxisAlignment` by name. The diagnostic sits on the class name and names the missing arguments. | — |
| `undisposed_controller` | A field of a `State` for which the `State` creates a `ChangeNotifier` (controllers, `FocusNode`, `ValueNotifier`) or an `AnimationController`, and never disposes it. The diagnostic sits on the field name. | — |
| `widget_key_format` | Advice, opt-in. The string literal of a `Key` or `ValueKey` that is not `snake_case` of two or more words, or whose text before the first interpolation is not `snake_case` ending with `_`. The diagnostic sits on the literal. | — |

`avoid_unhandled_unawaited` has no quick fix: `ignore()` drops the error without a trace, and an error that reaches the crash
reporting would vanish. The project decides by hand between `ignore()` and a `catchError` with a log. A `whenComplete` does not
handle the error, so its call is reported; an `unawaited` of a handled future is left alone.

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

### import_boundaries

The package has no layers of its own: the project describes which folders must not import which in the root
`analysis_options.yaml`, and the rule reports every `import` that breaks the map. Without the `import_boundaries` key the
rule is silent. Each entry says that the files in `from` must not import the targets in `deny`:

```yaml
codestyle_lints:
  disable: []
  import_boundaries:
    - name: bloc-data                                   # required; named in the diagnostic
      from: [lib/ui/**/bloc/**, lib/ui/**/*_bloc.dart]  # required; a string or a list of patterns
      except: [lib/ui/config/**]                        # optional; sources the entry does not apply to
      deny: [lib/data/**]                               # required; a string or a list of patterns
      allow: [lib/data/**/mock/**]                      # optional; targets that stay allowed inside deny
      hint: Try a domain interactor or model from lib/domain.   # optional
```

The diagnostic is a warning on the URI string of the directive:

```text
warning - lib/ui/billing/bloc/billing_bloc.dart:3:8 - Don't import 'lib/data/billing/billing_exception.dart' here (import boundary 'bloc-data'). Try a domain interactor or model from lib/domain. - import_boundaries
```

The text is `Don't import '<target>' here (import boundary '<name>').` followed by the `hint`; without a `hint` it is
`Try importing it from a layer that '<name>' allows.` Only the project knows the allowed path, so write it in `hint`.

**Matching.** The source is the path of the analyzed file from the package root, with `/`: `lib/ui/billing/bloc/billing_bloc.dart`.
The target is the URI of the `import`, reduced to one form, so the same file gets the same diagnostic from every spelling:

| URI in `lib/ui/billing/bloc/billing_bloc.dart` | Target |
| --- | --- |
| `package:fitplus/data/billing/billing_exception.dart` (the package's own name) | `lib/data/billing/billing_exception.dart` |
| `../../../data/billing/billing_exception.dart` | `lib/data/billing/billing_exception.dart` |
| `package:cloud_firestore/cloud_firestore.dart` | `package:cloud_firestore/cloud_firestore.dart` |
| `dart:io` | `dart:io` |

The own package name is the `name` of the package's `pubspec.yaml`. A pattern is compared with the whole string: `**`
is any number of segments (also none), `*` any characters inside one segment, `?` one character. An entry applies when
the source matches `from` and does not match `except`; it reports an import whose target matches `deny` and does not
match `allow`. A directive gets one diagnostic, from the first entry in map order that matches.

Examples of entries for typical project rules:

```yaml
codestyle_lints:
  import_boundaries:
    # Bloc files do not depend on the data layer.
    - name: bloc-data
      from: [lib/ui/**/bloc/**, lib/ui/**/*_bloc.dart]
      deny: lib/data/**
      hint: Try a domain interactor or model from lib/domain.
    # The domain layer does not know Firebase.
    - name: domain-firebase
      from: lib/domain/**
      deny: [package:cloud_firestore/**, package:firebase_core/**, package:cloud_functions/**]
      hint: Try a repository interface in lib/domain implemented in lib/data.
    # The shared layer does not import screens, except the shared widgets.
    - name: shared-layer
      from: [lib/ui/widgets/**, lib/theme/**, lib/utils/**]
      deny: lib/ui/**
      allow: lib/ui/widgets/**
```

Limits:

- only the URI of an `import` directive is checked: `export`, `part`, the URIs of a conditional import
  (`if (dart.library.io) '...'`) and what a library re-exports (`package:app_core/app_core.dart`) are not;
- a boundary is a warning; there is no softer level, so a map holds only what the project treats as an error to fix;
- an entry without `name`, `from` or `deny`, or with a value of the wrong type, is skipped without any message, and the
  other entries keep working: the plugin has no file to attach a message about the map to. Check a new entry with a
  trial import that it should forbid;
- the map is read from the root `analysis_options.yaml` of the analyzed package only, on every analysis run;
- `codestyle_lints: disable: [import_boundaries]` switches the rule off; the map and `disable` are read independently.

### avoid_parent_relative_import

An `import` or `export` under `lib/` whose URI goes through `..` is a warning on the URI string. The rule works without
settings; `codestyle_lints: disable: [avoid_parent_relative_import]` switches it off:

```text
warning - lib/ui/cart/cart_screen.dart:1:8 - Don't import a file through '..'. Try 'package:fitplus/domain/cart.dart'. - avoid_parent_relative_import
```

The correction is the `package:` form of the target: the package name from the package's `pubspec.yaml` and the path from
`lib/`. The quick fix "Import with 'package:'" replaces the URI with it. A target outside `lib/` gets the same diagnostic
without a fix, and its correction says to import a file under `lib/` through its `package:` path: `import '../tool/gen.dart';`
in `lib/a.dart` is one such case.

The rule covers the URI of each `import` and `export`, and the URI of each branch of a conditional one
(`import 'x.dart' if (dart.library.io) '../io/x.dart';`). It does not check:

- `part` and `part of`: a part belongs to its library, so the path to it is not an import;
- files outside `lib/`: `test/` and `bin/` have no `package:` path to their helpers;
- a relative URI without `..` (`./x.dart`, `bloc/cart_bloc.dart`).

The built-in lint `prefer_relative_imports` asks for relative imports of the same package's files, so with it enabled
this rule's `package:` imports are reported as well. The built-in `always_use_package_imports` asks for the form this rule
gives. A line is excluded with `// ignore: codestyle_lints/avoid_parent_relative_import`.

### avoid_router_bypass

The rule works as soon as the plugin is enabled, like `avoid_context_kit_alias`. The plugin does not know the call a
project accepts, but it names the bypass itself: `Navigator`, a global navigator key (`navigatorKey.currentState!.pop()`,
`navigatorKey.currentContext!.go('/x')`) and go_router. Without a section every bypass is reported with the correction
`Navigate through the project router.`, nothing is allowed, and the project's own router file is reported too; the project
closes it with an `allow` line, with `disable`, or with the `@codestyleRouter` annotation on its router class (see
the exceptions below). The `avoid_router_bypass` section of the root `analysis_options.yaml`
is optional: it adds the `hint` (the call that replaces the bypass) and the exceptions.

```yaml
codestyle_lints:
  avoid_router_bypass:
    allow:                                  # optional; files that are not checked
      - lib/routing/**
      - lib/ui/shared/widgets/dialogs/app_dialog_shell.dart
    allow_in_dialog_builder: true           # optional, default false; calls inside the builder of a modal window
    hint: Use router.pop(), or open the dialog through a pick*/show* method of AppRouter.   # optional
```

The diagnostic is a warning on the method name; `<hint>` is the `hint` of the section, or `Navigate through the project
router.` without one:

```text
warning - lib/ui/billing/billing_screen.dart:101:34 - Don't navigate with 'Navigator.maybePop' outside the project router. <hint> - avoid_router_bypass
```

The name in the message is `Navigator.<method>` for `Navigator.of(context).<method>()` and `Navigator.<method>(context)`,
`GoRouter.<method>` for a `GoRouter`, and `BuildContext.<method>` for the go_router extension on `BuildContext`.

**What is reported.** The rule follows the element of the called method, not the names in the source:

- `NavigatorState` and static `Navigator` methods that change the route stack: `push*`, `pop`, `maybePop`, `popUntil`,
  `popAndPushNamed`, `replace*`, `removeRoute*` and the `restorable*` variants;
- `GoRouter` methods and the go_router `BuildContext` extension methods `go`, `goNamed`, `push`, `pushNamed`,
  `pushReplacement`, `pushReplacementNamed`, `replace`, `replaceNamed`, `pop`, `popUntil`.

**What is not reported.** Reading the state is not navigation: `Navigator.of`, `Navigator.maybeOf`, `canPop`,
`GoRouter.of(context).state`, `GoRouter.maybeOf`. A project class with its own `pop` or `push` (`router.pop()`),
`StatefulNavigationShell.goBranch` and the creation of a `MaterialPageRoute` or `PageRouteBuilder` are not reported:
a screen shown through a route is reported once, on the `Navigator.push` call.

**Exceptions.**

- `allow` lists glob patterns over the path of the file from the package root, with `/`; they match like the patterns of
  `import_boundaries` (`**` is any number of segments, also none, `*` any characters inside one segment). Every call in
  a matching file is accepted.
- With `allow_in_dialog_builder: true` a call is accepted when it sits, at any closure depth, in the `builder` argument of
  `showDialog`, `showAdaptiveDialog`, `showCupertinoDialog`, `showCupertinoModalPopup` or `showModalBottomSheet`, or in the
  `pageBuilder` argument of `showGeneralDialog` (all from `package:flutter`, `package:material_ui` or `package:cupertino_ui`;
  a function of the same name in the project is not one). The same call in the `build` method of the
  dialog widget is reported: the builder is where a project wires the callbacks of the dialog.
- A class annotated with `@codestyleRouter` (a bare identifier without arguments, or with an import prefix such as
  `@fc.codestyleRouter`) accepts every call in its body at any depth: methods, constructors, field initializers and
  closures. The constant comes from `flutter_commons`; a project without it declares `const codestyleRouter = Object();`
  itself, and the plugin reads the name only. The annotation is not inherited: a subclass without it is checked, and a
  `mixin`, an `extension`, an `enum` or a top-level function is not closed by it, so their calls stay reported unless
  they are in an `allow` file. Another annotation (`@CodestyleRouter()`) does not count.

Limits:

- an `allow` that is not a list of strings, an `allow_in_dialog_builder` that is not a `bool` and a `hint` that is not a
  string are ignored without a message, and the plugin keeps working with the defaults; `avoid_router_bypass:` with
  no value or with a value of another type (`true`, a list) reads as no section: the defaults apply;
- the section is read from the root `analysis_options.yaml` of the analyzed package only, on every analysis run;
- `codestyle_lints: disable: [avoid_router_bypass]` switches the rule off, with the section and without it;
- a tear-off (`onTap: Navigator.of(context).pop`) is not a call and is not reported.

### avoid_unchecked_route_extra

go_router keeps `extra` only while the app pushes the route. A route restored from an address (a link, a restart of the
app) has no object, so a builder that requires it throws. The rule works as soon as the plugin is enabled, with no
settings. It reports the read that throws:

```dart
GoRoute(pageBuilder: (context, state) => MaterialPage(child: ReportScreen(visit: state.extra! as VisitModel)));
GoRoute(builder: (context, state) { final args = require(state.extra) as Args; return ArgsScreen(args); });
```

The diagnostic is a warning on the name `extra`:

```text
warning - lib/routing/app_routes.dart:467:34 - Don't require an object in 'extra' when the route is built. Try passing route values in path or query parameters, or check 'extra' with 'is' in the route's redirect. - avoid_unchecked_route_extra
```

**What is reported.** A read of `GoRouterState.extra` (`package:go_router`) inside the `builder` or `pageBuilder` argument of a
`GoRoute`, at any closure depth, when the read throws without the object:

- `state.extra!` and `state.extra! as T`;
- `state.extra as T` with a non-nullable `T`, also `(state.extra as Iterable).map(...)`;
- `require(state.extra)` of `package:flutter_commons`, also `require(state.extra) as T`.

**What is not reported.** A read that does not throw, or that only passes the object on:

- `state.extra as T?`, `state.extra as dynamic`, a cast to a typedef of a nullable type, `state.extra is T ? ... : ...`,
  `switch (state.extra) {...}`, `T.tryParse(state.extra)`;
- `arguments: state.extra` and `ExploreTab(extra: state.extra)`, a value handed on without a cast;
- a read outside a `builder` or `pageBuilder` of a `GoRoute`: in a `redirect`, or in a method of the router;
- an `extra` getter of another class, and a `GoRoute` that is not from `package:go_router`.

**The check in `redirect`.** The reads of a route are accepted when the `redirect` argument of the same `GoRoute` tests
`extra` with `is`: `state.extra is T`, or `is T` on a local variable initialized with `state.extra`:

```dart
GoRoute(
  redirect: (context, state) {
    final data = state.extra;
    return data is InvitationCelebrationModel ? null : '/';
  },
  builder: (context, state) => InvitationCelebrationScreen(data: state.extra! as InvitationCelebrationModel),
);
```

The rule matches the local variable by its name and does not check which type is tested: that is the review of the route.
An `is` test of an `extra` of another class does not count.
A `redirect` given as a function reference (not a literal function) is not looked into.

**Exceptions.** A read on the line right below a `// ignore: codestyle_lints/avoid_unchecked_route_extra` comment is not
reported; the comment states the reason. The analyzer applies the comment with the `codestyle_lints/` prefix; the form without
the prefix does not hide the diagnostic. `codestyle_lints: disable: [avoid_unchecked_route_extra]` switches the rule off.

### const_from_environment

`String.fromEnvironment` reads a value given with `--dart-define`, and the analyzer accepts the call only in a constant
context. Without `const` the value is not guaranteed to be read at compile time. The rule works as soon as the plugin is
enabled and reports the call on the constructor name:

```dart
final apiUrl = String.fromEnvironment('API_URL');
```

The diagnostic is a warning on the name `fromEnvironment`:

```text
warning - lib/config.dart:3:23 - 'String.fromEnvironment' works only in a constant context. Try adding 'const'. - const_from_environment
```

**What is reported.** A call of `fromEnvironment` of `String`, `int` or `bool`, and of `hasEnvironment` of `bool`, all from
`dart:core`, that is not `const` and is not in a constant context:

- `final a = String.fromEnvironment('A');`, `int.fromEnvironment('N', defaultValue: 3)`;
- `if (bool.hasEnvironment('X'))`.

**The quick fix.** "Add 'const'" puts `const` before the call, in place of `new`. It is offered when every argument is a
constant, so the call can be constant:

```dart
final apiUrl = const String.fromEnvironment('API_URL');
```

A call with an argument that is not a constant, such as `String.fromEnvironment(name)`, is reported without a correction:
such a call cannot be made constant and has to be rewritten.

**What is not reported.** A call that is already constant or is in a constant context: an explicit `const` (`const String.fromEnvironment('A')`),
a `const` variable or a `static const` field, an element of a `const` collection, an argument of a `const` constructor,
a default value of a parameter, and an annotation argument. A `fromEnvironment` or `hasEnvironment` of another class or
library is not reported.

**Exceptions.** `codestyle_lints: disable: [const_from_environment]` switches the rule off.

### avoid_on_prefixed_event

A Bloc event names the action, so its class does not start with `On`: `On` is the prefix of the shared `OnInit` only.
The rule reports the name of a class whose name starts with `On` followed by an uppercase letter, when `BlocEvent` of
`flutter_commons` is among its supertypes, directly or through a parent event class:

```dart
abstract class ShopListEvents implements BlocEvent {}

class OnShopTapped extends ShopListEvents {} // reported: name the action, such as ShopTapped
class ShopTapped extends ShopListEvents {}
```

The rule does not report `OnInit` of `flutter_commons`, a class without `BlocEvent`, a `BlocEvent` of another package, or
names such as `Online` and `Once`. A local class named `OnInit` is reported. The rule works as soon as the plugin is
enabled and has no quick fix: a rename touches every place that creates the event.

**Exceptions.** `codestyle_lints: disable: [avoid_on_prefixed_event]` switches the rule off, and a single line is excluded
with `// ignore: codestyle_lints/avoid_on_prefixed_event`.

### avoid_silent_catch

An empty `catch` must not swallow an error silently. The rule reports the `catch` keyword of a catch clause whose exception
parameter is named only with underscores, and whose block has no statement and no comment inside its braces:

```dart
void f() {
  try {
    int.parse('x');
  } catch (_) {} // reported: log the error or explain why it is ignored
}
```

A comment inside the braces (`catch (_) { /* invalid input is ignored by design */ }`) or a statement in the block clears
the warning; the stack trace parameter does not change the result, and a comment above `catch` or after `}` does not count.
The rule covers `on FormatException catch (_) {}` too. `empty_catches` of `flutter_lints` covers `catch (e) {}`, and
`on FormatException {}` without `catch` is not reported. The rule has no quick fix: the author chooses between logging the
error and explaining it. The warning says `Don't swallow an error in an empty catch.` and its correction is
`Try logging it with warn(...), or explain why inside the block.`

**Exceptions.** `codestyle_lints: disable: [avoid_silent_catch]` switches the rule off, and a single line is excluded with
`// ignore: codestyle_lints/avoid_silent_catch`.

### avoid_raw_color

UI code takes its colors from the UI kit, so that a theme can change them. With `enable: [avoid_raw_color]` the rule
advises on a color taken from Flutter's palette or written as a number:

```dart
Container(color: Colors.grey); // reported on Colors.grey
Container(color: Colors.red.shade100); // reported on Colors.red
Container(color: Colors.black.withValues(alpha: .5)); // reported on Colors.black
Container(color: const Color(0xFF1E1E1E)); // reported
Container(color: Color.fromARGB(255, 0, 0, 0)); // reported
Container(color: context.kit.textPrimary); // the replacement
```

It does not report `Colors.transparent`, a color computed from a value (`Color(value)`, `Color(int.parse(hex))`),
`CupertinoColors`, and generated code (`.g.dart`, `.freezed.dart`, `.gen.dart`, or a `GENERATED CODE` header).

The message is `Don't use a raw color in UI code.`, the correction is
`Try a color of the UI kit (context.kit); in a theme file, ignore the rule for the file.`

**Exceptions.** There is no list of folders. A theme file or a file of the UI kit, where raw colors belong, ignores the
rule for the whole file:

```dart
// ignore_for_file: codestyle_lints/avoid_raw_color
import 'package:flutter/material.dart';

const kitSurface = Color(0xFF1E1E1E);
```

A color that is the same in both themes keeps one line, with the reason next to it:

```dart
// The brand logo keeps its color in both themes.
// ignore: codestyle_lints/avoid_raw_color
const brandColor = Color(0xFFFF6600);
```

The name of the plugin is part of both comments: without `codestyle_lints/` they do not drop the diagnostic.

### avoid_asset_path_string

A project that generates the `Assets` class with FlutterGen names an asset by its accessor, so that a renamed or removed
file breaks the build instead of the screen. With `enable: [avoid_asset_path_string]` the rule advises on a path written
as a string in a file under `lib/`:

```dart
SvgIcon('assets/vector/close.svg'); // reported on the literal
const logo = 'assets/images/logo.png'; // reported
Image.asset('assets/icons/$name.png'); // reported: the string starts with assets/
SvgIcon(Assets.vector.close); // the replacement
```

A project without FlutterGen does not enable the rule; the plugin does not detect FlutterGen by itself.

The rule does not read the generated class, so a path that `Assets` does not list is reported too: a font declared only
under `fonts:`, a file added after the last generation, a path to a file that does not exist. Regenerate the class, declare
the file under `assets:`, fix the path, or ignore the line.

**What is not reported.**

- A plain literal that names a folder: its last segment has no `.`, such as `'assets/translations'`, the `path:` of
  `EasyLocalization`, or a prefix (`'assets/mocks/'`). `Assets` has no accessor for a folder.
- A string that does not start with `assets/`: `'https://x/assets/a.png'`, `'my_assets/x.png'`, `'$folder/a.png'`.
- The URI of an `import`, `export` or `part`.
- A file outside `lib/`, and generated code (`.g.dart`, `.freezed.dart`, `.gen.dart`, or a `GENERATED CODE` header).

An interpolated string is reported whatever follows the first interpolation, so a folder or a file without its extension
built this way (`'assets/mocks/cases/$id'`, `'assets/images/flag_$code'`) is reported too.

The message is `Don't reference an asset by a path string.`, the correction is
`Try the generated Assets class (FlutterGen).`

**Exceptions.** A path that has to stay a string, such as a file read with `rootBundle` by a computed name, keeps one line
with the reason next to it; a whole file uses `ignore_for_file`. A generated file without one of the marks above is
excluded the same way.

```dart
// The pdf package takes the font as bytes of this path.
// ignore: codestyle_lints/avoid_asset_path_string
const boldFont = 'assets/fonts/Mono-Bold.ttf';
```

### prefer_edge_insets_symmetric_or_only

`EdgeInsets.fromLTRB` with four sides has a shorter form when the sides repeat or are zero. With
`enable: [prefer_edge_insets_symmetric_or_only]` the rule advises on it:

```dart
EdgeInsets.fromLTRB(16, 8, 16, 8); // Try 'EdgeInsets.symmetric(horizontal: 16, vertical: 8)'.
const EdgeInsets.fromLTRB(16, 0, 16, 0); // Try 'const EdgeInsets.symmetric(horizontal: 16)'.
EdgeInsets.fromLTRB(8, 8, 8, 8); // Try 'EdgeInsets.all(8)'.
EdgeInsets.fromLTRB(0, 0, 0, 0); // Try 'EdgeInsets.zero'.
EdgeInsets.fromLTRB(16, 8, 0, 0); // Try 'EdgeInsets.only(left: 16, top: 8)'.
```

Two sides are equal when their source text is the same, or when both are number literals of the same value (`16` and
`16.0`); `16.w` and `16.h` are different. `0` and `0.0` are zero. The shorthand is `zero` for four zeros, `all` for four
equal sides, `symmetric` when left equals right and top equals bottom (a zero pair is left out), and `only` with the
non-zero sides otherwise. The quick fix replaces the creation with that shorthand and keeps the `const` keyword, except before `zero`, a static
field that takes none.

The message is `Prefer 'EdgeInsets.symmetric' or 'EdgeInsets.only' over 'EdgeInsets.fromLTRB'.`, the correction is
`Try '<shorthand>'.`

It does not report `EdgeInsetsDirectional.fromSTEB`, `EdgeInsets.fromViewPadding`, a creation with named arguments or
without four sides, and generated code (`.g.dart`, `.freezed.dart`, `.gen.dart`, or a `GENERATED CODE` header).

### member_order

The code style orders the members of a widget and a Bloc for top-down reading: what the class takes and shows first, its
fields last. With `enable: [member_order]` the rule ranks each member and reports the first one that stands below a member
of a higher rank:

| Rank | Widget (`StatelessWidget`, `StatefulWidget`, `State`) | Bloc / Cubit (`BlocBase` of `package:bloc`) |
| --- | --- | --- |
| 1 | constructors; `final` instance fields of the widget class (its input) | constructors |
| 2 | `build`, `buildContent`, `createState` | `onInit`, `onClose` |
| 3 | composition methods `buildXxx`, private `_buildXxx` or public `buildXxx` (not `build`, `buildContent`) | event handlers: a method passed to `on<X>(...)` in a constructor |
| 4 | lifecycle: `initState`, `didChangeDependencies`, `didUpdateWidget`, `activate`, `deactivate`, `dispose`, `reassemble`; the `BlocWidgetState` hooks that give the widget its Bloc, `onCreateBloc` and `onProvideBloc` | — |
| 5 | handlers: methods named `_on…` or `on…`, `onReactions` included | — |
| 6 | other methods | other methods, `close` included |
| 7 | fields of a `State`, getters, setters, `static` members and constants | fields, getters, setters, `static` members |

```dart
class _PlansScreenState extends State<PlansScreen> {
  final _controller = ScrollController();

  @override
  Widget build(BuildContext context) => ListView(controller: _controller); // member_order on build
}
```

The message is `'<member>' (<category>) should come before <category of the member above>.`, for example
`'build' (build) should come before fields.`; the correction gives the whole order for the kind of class:
`Try ordering members: constructor and input fields, build, buildXxx, lifecycle, handlers, other methods, State fields, getters and static members.`
for a widget and
`Try ordering members: constructor, onInit and onClose, on<Event> handlers, other methods, fields, getters and static members.`
for a Bloc.

A `buildXxx` method is a composition method with or without the underscore: the name is `build` followed by a capital
letter, a digit or `_`. Whether it should be private is not a matter of order and is not checked. `onCreateBloc` and
`onProvideBloc` set up the Bloc of the widget for its lifetime, so they rank as lifecycle and come after `build`;
`onReactions` answers the Bloc and ranks as a handler.

**A `buildXxx` method and its handler may stay together.** A handler (rank 5) right after a `buildXxx` method counts as
rank 3, so `build`, `_buildList`, `_onItemTap`, `_buildFooter`, `initState` is not reported. Only the one handler right
after the method joins it.

**Not checked:**

- the order of the `buildXxx` methods among themselves, such as their order of appearance in `build`: that needs a match
  of the calls and gives noise;
- that `onInit` is the first of the Bloc handlers: `bloc_on_init_not_first` of `flutter_commons_lints` checks it, here
  `onInit` and `onClose` share rank 2;
- a class that is neither a widget, a `State` nor a Bloc (models, interactors, Bloc states), and generated code (`.g.dart`,
  `.freezed.dart`, `.gen.dart`, or a `GENERATED CODE` header).

A class with a primary constructor declares it in the header, which counts as rank 1, so its body starts at rank 2. The
rule reports existing code too, so a project sees it in the files it changes and does not reorder untouched classes.

### UI handles

Tests and Flutter Driver find an interactive control by a stable handle: a `ValueKey<String>` named `<screen>_<element>`,
an item key built from the item id, and a `tooltip` on an icon-only button. Four advice rules check these handles. Each is
switched on by its own name, so a project takes the ones it needs:

```yaml
codestyle_lints:
  enable: [missing_widget_key, widget_key_format, index_widget_key, icon_button_without_tooltip]
  ui_handles:
    widgets: [AppButton, AppIconButton] # optional: the project's UI kit controls
```

The rules report on existing code too, so a project sees them in the files it changes and does not retrofit untouched
screens: `style_check.py` lists info diagnostics of the changed files only.

```dart
ElevatedButton(onPressed: _buy, child: label); // missing_widget_key on ElevatedButton
ElevatedButton(key: const ValueKey('plans_buy'), onPressed: _buy, child: label); // not reported
ValueKey('BuyButton'); // widget_key_format: not snake_case
ValueKey('buy'); // widget_key_format: one word
ValueKey('tile${plan.id}'); // widget_key_format: the prefix does not end with '_'
ValueKey('plan_tile_${plan.id}'); // not reported
ListView.builder(itemBuilder: (context, i) => Tile(key: ValueKey('row_$i'))); // index_widget_key
ListView.builder(itemBuilder: (context, i) => Tile(key: ValueKey('row_${items[i].id}'))); // not reported
IconButton(icon: const Icon(Icons.close), onPressed: _close); // icon_button_without_tooltip
```

**`missing_widget_key`.** The interactive controls are `ElevatedButton`, `FilledButton`, `OutlinedButton`, `TextButton`,
`IconButton`, `FloatingActionButton`, `TextField`, `TextFormField`, `Checkbox`, `Switch` and `Radio` with any constructor,
and `ListTile`, `InkWell` and `GestureDetector` with `onTap` or `onLongPress`, all of `package:flutter` or
`package:material_ui`. A class of the project is a control when it is listed under `ui_handles: widgets:` (a class name,
matched in any library). Inside the declaration of a listed class or of its `State` its own Flutter controls are not reported: the place
that uses the class carries the key. A `widgets` value that is not a list of strings is ignored. The message is
`The interactive widget '<name>' has no key.`, the correction is
`Try a key such as 'ValueKey('<screen>_<element>')' so that a UI check finds the widget.`

**`widget_key_format`.** A plain literal matches `^[a-z0-9]+(_[a-z0-9]+)+$`; in an interpolated string the text before the
first interpolation is `snake_case` and ends with `_`. A string that starts with an interpolation, a key from a constant
or another expression, and `ObjectKey` are not checked. The rule does not compare the `<screen>` part with the screen: the
screen name is not derived reliably from the code. The message is
`The widget key isn't named '<screen>_<element>' in snake_case.`, the correction is
`Try a name such as 'plans_buy_button', or a prefix such as 'plan_tile_' before an interpolation.`

**`index_widget_key`.** The `index` is the second parameter of the `itemBuilder` or `separatorBuilder` of `ListView`
(`builder`, `separated`), `GridView.builder` and `PageView.builder`, and of the builder of `SliverChildBuilderDelegate`
(`package:flutter` or `package:material_ui`). An index that only selects the item (`items[i].id`) is not a use; any other
use is, including `items.elementAt(i)`. Other builders (`SliverList.builder`, a project's own list) are not checked. The
message is `Don't build a widget key from the list index.`, the correction is
`Try a key built from the item id, such as 'ValueKey('plan_tile_${plan.id}')'.`

**`icon_button_without_tooltip`.** Only `IconButton` is checked: an icon-only control of another kind is not told apart
from one with text without its `Semantics`, so it is not reported. An `IconButton` that is the `child` of a `Tooltip`, or
of a `Semantics` with a `label`, is labeled by that parent and is not reported. The rule does not check that the tooltip is
translated. The message is `The 'IconButton' has no tooltip.`, the correction is
`Try a 'tooltip' that names the action; it labels the button for accessibility and UI checks.`

**A repeated key is not checked.** Variants of one element that never show together (the branches of an `if`, an early
`return`, a wide and a narrow layout) share a key on purpose, so a UI check finds the element in either variant. Two
siblings with one key in a `children` list fail at the first build with Flutter's `Duplicate keys found` assertion; a
repeat in subtrees that are not siblings is not found by static analysis.

None of the four rules reports generated code (`.g.dart`, `.freezed.dart`, `.gen.dart`, or a `GENERATED CODE` header). One
place is excluded with `// ignore: codestyle_lints/<rule>`.

### restricted_api

The package forbids nothing by itself: the project lists what its files must not use and what to use instead. Without the
list the rule reports nothing. The diagnostic is info, so it does not fail `dart analyze` while old code still uses the API.

```yaml
codestyle_lints:
  restricted_api:
    - name: [Checkbox, Switch]     # required; a string or a list
      library: flutter             # optional; a package name, or a URI such as dart:ui
      from: lib/ui/**              # optional, default lib/**
      except: lib/ui/kit/**        # optional
      hint: Try AppCheckbox or AppSwitch.   # optional
```

A name is compared with what the reference resolves to:

- `Checkbox`, `uikit`: a class or a top-level declaration;
- `Colors.red`, `SizedBox.shrink`: a member or a named constructor of its owner;
- `extension<UiKit>`: a generic call with that type argument, of any owner.

The first matching entry wins. The file that declares the API, import combinators, documentation comments and generated
code are not reported. An entry without `name`, or with a value of the wrong type, is skipped without a message, so check a
new entry with a use that it should report. `codestyle_lints: disable: [restricted_api]` switches the rule off.

### gesture_without_feedback

Unlike `InkWell`, a `GestureDetector` gives no sound or vibration on a tap. The rule follows the handler of `onTap`: a
closure, or a method or function of the same file, also one that the handler calls.

```dart
GestureDetector(onTap: onOpen, child: card); // reported: the callback comes from elsewhere
GestureDetector(onTap: Feedback.wrapForTap(onOpen, context), child: card);
GestureDetector(
  onTap: () {
    Feedback.forTap(context);
    open();
  },
  child: card,
);
```

A `null` handler, an empty one and one that only removes the focus (`unfocus()`, `requestFocus(FocusNode())`) are not
reported.

## Adding a rule

1. Add `lib/src/rules/<rule_name>.dart` with an `AnalysisRule` subclass and a `LintCode` of the same name.
   Use `DiagnosticSeverity.WARNING`, or `DiagnosticSeverity.INFO` for an opt-in advice rule.
2. Register it in `lib/main.dart` with `registry.registerWarningRule(...)`.
3. Add positive and negative tests to `test/`, based on `test/rule_test_base.dart`. Add a stub to that base only when
   the rule inspects a new declaration.
4. Read the project switch from `lib/src/settings.dart`: a warning rule checks `isRuleDisabled(context, name)`
   (`codestyle_lints: disable:`), an advice rule checks `isRuleEnabled(context, name)` (`codestyle_lints: enable:`).
5. Add a line to the `consumer` job of `.github/workflows/ci.yml` that checks the new diagnostic.

## Development

Requires Dart 3.11 or newer. The `plugin` CI job runs the commands below on Dart 3.13.7; the `consumer` job runs
Flutter 3.47.9 with a consumer project that enables this checkout through the `plugins:` record.

```sh
dart pub get
dart analyze
dart test
```
