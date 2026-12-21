import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:yaml/yaml.dart';

/// Key of the project options section that holds the rules switched off, the import boundaries and the router bypass settings.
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
Set<String> disabledRules(String? source) {
  final section = _section(source);
  final disabled = section is YamlMap ? section['disable'] : null;
  if (disabled is! YamlList) {
    return {};
  }
  return {
    for (final item in disabled)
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

/// The `avoid_router_bypass` section of the options text [source]; `null` when the key is missing, so the rule stays off.
///
/// The key enables the rule when its value is a map or empty. A field of the wrong type is ignored: `allow` that is
/// not a list of strings, `allow_in_dialog_builder` that is not a `bool` and `hint` that is not a string take the defaults.
RouterBypassSettings? routerBypassSettings(String? source) {
  final section = _section(source);
  if (section is! YamlMap || !section.containsKey('avoid_router_bypass')) {
    return null;
  }
  final value = section['avoid_router_bypass'];
  if (value != null && value is! YamlMap) {
    return null;
  }
  final map = value as YamlMap?;
  final allow = map?['allow'];
  final inDialog = map?['allow_in_dialog_builder'];
  final hint = map?['hint'];
  return RouterBypassSettings(
    allow: allow is YamlList && allow.every((item) => item is String) ? [for (final item in allow) item as String] : const [],
    allowInDialogBuilder: inDialog is bool && inDialog,
    hint: hint is String ? hint : null,
  );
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
bool isRuleDisabled(RuleContext context, String rule) => disabledRules(_optionsSource(context)).contains(rule);

/// The `import_boundaries` map of the `analysis_options.yaml` of the package root.
List<ImportBoundary> projectImportBoundaries(RuleContext context) => importBoundaries(_optionsSource(context));

/// The `avoid_router_bypass` settings of the `analysis_options.yaml` of the package root; `null` without the section.
RouterBypassSettings? projectRouterBypassSettings(RuleContext context) => routerBypassSettings(_optionsSource(context));
