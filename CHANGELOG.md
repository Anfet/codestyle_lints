# Changelog

## 0.1.0

### Analyzer plugin

- Initial release in its own repository. The package was moved from `flutter_commons` (`dev`, `db372be`, folder
  `codestyle_lints`) with its rules, tests and settings unchanged; the history stays in `flutter_commons`.
- `avoid_context_kit_alias` warning for a local variable initialized with `context.kit`. A project enables the plugin with
  a `plugins:` git record in its root `analysis_options.yaml` and switches the rule off with `codestyle_lints: disable:`.
