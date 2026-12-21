import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:yaml/yaml.dart';

/// Key of the project options section that holds the rules switched off.
const settingsKey = 'codestyle_lints';

/// Rule names listed under `codestyle_lints: disable:` in the options text [source].
///
/// A missing key, broken YAML or a `disable` value that is not a list yields
/// no rules. Non-string items are skipped; names that match no rule are kept
/// and never match anything.
Set<String> disabledRules(String? source) {
  if (source == null) {
    return {};
  }
  final Object? options;
  try {
    options = loadYaml(source);
  } catch (_) {
    return {};
  }
  final section = options is YamlMap ? options[settingsKey] : null;
  final disabled = section is YamlMap ? section['disable'] : null;
  if (disabled is! YamlList) {
    return {};
  }
  return {
    for (final item in disabled)
      if (item is String) item,
  };
}

/// Whether [rule] is switched off by the `analysis_options.yaml` of the
/// package root. The file is read on every analysis run.
bool isRuleDisabled(RuleContext context, String rule) {
  final root = context.package?.root;
  if (root == null) {
    return false;
  }
  final file = root.getFile('analysis_options.yaml');
  final String? source;
  try {
    source = file.exists ? file.readAsStringSync() : null;
  } catch (_) {
    return false;
  }
  return disabledRules(source).contains(rule);
}
