import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:yaml/yaml.dart';

/// Key of the project options section that holds the rules switched off or on, the import boundaries, the router bypass
/// and the UI handle settings.
const settingsKey = 'codestyle_lints';

/// The `codestyle_lints` section of the options text [source]; `null` when it is missing or the YAML is broken.
Object? _section(String? source) {
  if (source == null) {
    return null;
  }
  try {
    final options = loadYaml(source);
    return options is YamlMap ? options[settingsKey] : null;
  } catch (_) {
    return null;
  }
}

/// Rule names listed under `codestyle_lints: disable:` in the options text [source].
///
/// A missing key, broken YAML or a `disable` value that is not a list yields
/// no rules. Non-string items are skipped; names that match no rule are kept
/// and never match anything.
Set<String> disabledRules(String? source) => _ruleNames(source, 'disable');

/// Rule names listed under `codestyle_lints: enable:` in the options text [source]: the advice rules that a project switches
/// on. A broken or missing value is read as in [disabledRules].
Set<String> enabledRules(String? source) => _ruleNames(source, 'enable');

Set<String> _ruleNames(String? source, String key) {
  final section = _section(source);
  final names = section is YamlMap ? section[key] : null;
  if (names is! YamlList) {
    return {};
  }
  return {
    for (final item in names)
      if (item is String) item,
  };
}

/// One entry of `codestyle_lints: import_boundaries:`: files matching [from] (and not [except]) must not import
/// targets matching [deny] (and not [allow]). The patterns are `**`/`*` globs over `/`-separated paths.
class ImportBoundary {
  const ImportBoundary({
    required this.name,
    required this.from,
    required this.deny,
    this.except = const [],
    this.allow = const [],
    this.hint,
  });

  final String name;
  final List<String> from;
  final List<String> except;
  final List<String> deny;
  final List<String> allow;
  final String? hint;
}

/// Entries of `codestyle_lints: import_boundaries:` in the options text [source], in map order.
///
/// A missing key, broken YAML or a value that is not a list yields no entries. An entry without `name`, `from`
/// or `deny`, or with a value of the wrong type (`name` and `hint` are strings; the other keys are a string or a
/// list of strings), is skipped and the others stay in force.
List<ImportBoundary> importBoundaries(String? source) {
  final section = _section(source);
  final entries = section is YamlMap ? section['import_boundaries'] : null;
  if (entries is! YamlList) {
    return [];
  }
  return [
    for (final entry in entries)
      if (_boundary(entry) case final boundary?) boundary,
  ];
}

ImportBoundary? _boundary(Object? entry) {
  if (entry is! YamlMap) {
    return null;
  }
  final name = entry['name'];
  final from = _patterns(entry['from']);
  final deny = _patterns(entry['deny']);
  final except = entry.containsKey('except') ? _patterns(entry['except']) : const <String>[];
  final allow = entry.containsKey('allow') ? _patterns(entry['allow']) : const <String>[];
  final hint = entry['hint'];
  if (name is! String || name.isEmpty || from == null || deny == null || except == null || allow == null) {
    return null;
  }
  if (entry.containsKey('hint') && hint is! String) {
    return null;
  }
  return ImportBoundary(name: name, from: from, deny: deny, except: except, allow: allow, hint: hint as String?);
}

/// One entry of `codestyle_lints: restricted_api:`: files matching [from] (and not [except]) must not use the APIs
/// named by [names], narrowed to [libraries] when the list is not empty.
class RestrictedApi {
  const RestrictedApi({required this.names, this.libraries = const [], this.from = const ['lib/**'], this.except = const [], this.hint});

  final List<String> names;

  /// Package names or whole library URIs.
  final List<String> libraries;
  final List<String> from;
  final List<String> except;
  final String? hint;
}

/// Entries of `codestyle_lints: restricted_api:` in the options text [source], in list order.
///
/// A missing key, broken YAML or a value that is not a list yields no entries. An entry without `name`, or with a value of
/// the wrong type (`hint` is a string; the other keys are a string or a list of strings), is skipped.
List<RestrictedApi> restrictedApis(String? source) {
  final section = _section(source);
  final entries = section is YamlMap ? section['restricted_api'] : null;
  if (entries is! YamlList) {
    return [];
  }
  return [
    for (final entry in entries)
      if (_restrictedApi(entry) case final api?) api,
  ];
}

RestrictedApi? _restrictedApi(Object? entry) {
  if (entry is! YamlMap) {
    return null;
  }
  final names = _patterns(entry['name']);
  final libraries = entry.containsKey('library') ? _patterns(entry['library']) : const <String>[];
  final from = entry.containsKey('from') ? _patterns(entry['from']) : const ['lib/**'];
  final except = entry.containsKey('except') ? _patterns(entry['except']) : const <String>[];
  final hint = entry['hint'];
  if (names == null || libraries == null || from == null || except == null || (entry.containsKey('hint') && hint is! String)) {
    return null;
  }
  return RestrictedApi(names: names, libraries: libraries, from: from, except: except, hint: hint as String?);
}

/// The `codestyle_lints: avoid_router_bypass:` section: where navigation outside the project router stays allowed.
class RouterBypassSettings {
  const RouterBypassSettings({this.allow = const [], this.allowInDialogBuilder = false, this.hint});

  /// Glob patterns over the `/`-separated path of the file from the package root; a matching file is not checked.
  final List<String> allow;

  /// Whether a call inside the `builder` of a modal-window function (`showDialog`...) is allowed.
  final bool allowInDialogBuilder;

  /// The project's replacement for the navigation call, shown as the correction.
  final String? hint;
}

/// The `avoid_router_bypass` settings of the options text [source]. The section is optional: without the key, with a missing
/// or unreadable file, and with a value that is not a map, the defaults apply (nothing allowed, no hint).
///
/// An empty key is a section with the defaults. A field of the wrong type is ignored: `allow` that is not a list of
/// strings, `allow_in_dialog_builder` that is not a `bool` and `hint` that is not a string take the defaults.
RouterBypassSettings routerBypassSettings(String? source) {
  final section = _section(source);
  final value = section is YamlMap ? section['avoid_router_bypass'] : null;
  final map = value is YamlMap ? value : null;
  final allow = map?['allow'];
  final inDialog = map?['allow_in_dialog_builder'];
  final hint = map?['hint'];
  return RouterBypassSettings(
    allow: allow is YamlList && allow.every((item) => item is String) ? [for (final item in allow) item as String] : const [],
    allowInDialogBuilder: inDialog is bool && inDialog,
    hint: hint is String ? hint : null,
  );
}

/// Class names listed under `codestyle_lints: ui_handles: widgets:` in the options text [source]: the project's UI kit
/// controls that the key advice treats as interactive.
///
/// The section is optional. A missing key, broken YAML, a `ui_handles` value that is not a map and a `widgets` value that
/// is not a list of strings yield no names.
Set<String> uiHandleWidgets(String? source) {
  final section = _section(source);
  final value = section is YamlMap ? section['ui_handles'] : null;
  final widgets = value is YamlMap ? value['widgets'] : null;
  if (widgets is! YamlList || !widgets.every((item) => item is String)) {
    return {};
  }
  return {for (final item in widgets) item as String};
}

/// A string or a list of strings as a list; `null` for any other value.
List<String>? _patterns(Object? value) {
  if (value is String) {
    return [value];
  }
  if (value is YamlList && value.every((item) => item is String)) {
    return [for (final item in value) item as String];
  }
  return null;
}

/// The folders of a package whose files `ignore_tests: true` leaves unchecked.
const _testFolders = ['test/', 'integration_test/', 'test_driver/'];

/// Whether the project of the options text [source] leaves its tests unchecked: it does unless it sets
/// `codestyle_lints: ignore_tests: false`.
bool ignoresTests(String? source) {
  final section = _section(source);
  return section is! YamlMap || section['ignore_tests'] != false;
}

/// Whether the analyzed library is a test of its package and the project leaves tests unchecked.
bool isIgnoredTest(RuleContext context) {
  final root = context.package?.root.path;
  if (root == null) {
    return false;
  }
  final path = context.definingUnit.file.path.replaceAll('\\', '/');
  final prefix = '${root.replaceAll('\\', '/')}/';
  if (!path.startsWith(prefix) || !_testFolders.any(path.substring(prefix.length).startsWith)) {
    return false;
  }
  return ignoresTests(_optionsSource(context));
}

/// Text of the `analysis_options.yaml` of the package root, or `null` when it is missing or unreadable.
/// The file is read on every analysis run.
String? _optionsSource(RuleContext context) {
  final root = context.package?.root;
  if (root == null) {
    return null;
  }
  final file = root.getFile('analysis_options.yaml');
  try {
    return file.exists ? file.readAsStringSync() : null;
  } catch (_) {
    return null;
  }
}

/// Whether [rule] is switched off by the `analysis_options.yaml` of the package root.
bool isRuleDisabled(RuleContext context, String rule) => isIgnoredTest(context) || disabledRules(_optionsSource(context)).contains(rule);

/// Whether [rule] is switched on by the `analysis_options.yaml` of the package root.
bool isRuleEnabled(RuleContext context, String rule) => !isIgnoredTest(context) && enabledRules(_optionsSource(context)).contains(rule);

/// The `import_boundaries` map of the `analysis_options.yaml` of the package root.
List<ImportBoundary> projectImportBoundaries(RuleContext context) => importBoundaries(_optionsSource(context));

/// The `restricted_api` list of the `analysis_options.yaml` of the package root.
List<RestrictedApi> projectRestrictedApis(RuleContext context) => restrictedApis(_optionsSource(context));

/// The `avoid_router_bypass` settings of the `analysis_options.yaml` of the package root; the defaults without the section.
RouterBypassSettings projectRouterBypassSettings(RuleContext context) => routerBypassSettings(_optionsSource(context));

/// The `ui_handles: widgets:` class names of the `analysis_options.yaml` of the package root.
Set<String> projectUiHandleWidgets(RuleContext context) => uiHandleWidgets(_optionsSource(context));
