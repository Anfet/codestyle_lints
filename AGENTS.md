# AGENTS

Guidance for agents working in this repository.

## Scope

`codestyle_lints` is an analyzer plugin with project code style rules. The rules, their tests and the settings reader are
the whole package. Projects enable it with a `plugins:` git record (see `README.md`).

## Documentation language

All documentation is in English: `README.md`, `CHANGELOG.md`, `AGENTS.md`, and source comments.

## Checks

Run in the repository root:

```sh
dart pub get
dart analyze
dart test
```

CI (`.github/workflows/ci.yml`) runs the same commands on Dart 3.13.7 in the `plugin` job. The `consumer` job checks the
diagnostics on a consumer project that enables this checkout.

## Branches, tags and publishing

- Work is on `dev`, the default branch. `master` is protected and takes changes only through a pull request from `dev`.
- Pushes, tags and releases happen only on the Engineer's request.

## Rules

- A rule message and its quick fix text are part of the public contract, and the `consumer` job checks them.
- Add a rule by following "Adding a rule" in `README.md`.
