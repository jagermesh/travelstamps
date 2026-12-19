# Testing

How tests are written in Roampass. The rules that are always on (tests first, when a test is required) are in `AGENTS.md`; the roles are in `agent-pipeline.md`. Fill the "Setup" section once per project; the rest is common.

## Setup (project)

- Framework: Swift Testing (`import Testing`). Test folder: `Tests/RoampassCoreTests`. Fixtures: `Tests/RoampassCoreTests/Fixtures/` (add `resources:` to the test target in `Package.swift` only if the task needs bundled files; otherwise inline strings). New tests use Swift Testing; an existing XCTest file stays as it is.
- Whole suite and checks: `./Scripts/check.sh`. Full check with build: `./Scripts/check.sh --build`. One class or file: `swift test --disable-xctest --filter <TestName>`.
- A new test file that needs registering (a list in a runner script, a project generator) is registered in the same change; the writer says so in its report.
- Name a test after the behavior (`steamPriceZeroIsNeverTreatedAsFree`, `isbn10AndIsbn13OfSameEditionAreDuplicates`). One behavior per test.

## What is tested

Required: a change to an algorithm, parser, model, merge / import rule, adapter to an outside service, or access / visibility rule needs a test that fails without the change.

**Pure logic first.** If the logic sits in a view or a controller, the developer moves it into a plain function or type that takes values and returns values, and the test targets that. Layering rule: the pure-logic folder has no UI imports.

**Needs no test:** view-only layout, styling, colors, copy, wiring with no logic change, regenerating a generated file, build scripts, documentation.

## Isolation (hard)

A test never touches anything outside its own process and temp directory:

- **No network.** No real hosting service, CRM, store, AI provider. Adapters are tested with recorded fixtures: one per response shape, plus malformed, empty and missing-field input. A source error must never become a plausible default (a $0 price, an empty-but-"fresh" list). Live checks live in a separate smoke script that is not part of the suite.
- **No secrets.** Code that needs one takes it as a parameter or through a protocol; the test passes an in-memory value that does not look like a real token (`"test-secret"`). No Keychain.
- **No real user data.** Do not read the standard preferences suite, the app's real support directory, the home folder or a real checkout. A store takes its location (or a throwaway suite name) from the test, and removes it afterwards.
- **No real database except the test one.** If the project has a test database, a test reaches a database only through the one marked group / helper that points at it, or uses none (pure data, mocks, an in-memory fake that opens no connection). Never connect to the working database, create databases, or copy structure or rows from another one; a missing table arrives through a patch. A violation is the most severe test-review finding.
- **No dependence on time, locale, time zone, machine path or current date.** Inject the clock; compare against fixed strings.
- **No order dependence, no shared mutable state.** Each test builds its own fixtures. No fixed sleeps: wait for a condition.
- **Cleanup.** Temp files and directories are removed (`tearDown` / `defer`).

If the code under test cannot be isolated this way, the first step is a small refactor (an injected dependency) made by the developer; the writer reports it as an open question.

## Assertions

- Real assertions on returned values, document text, stored data or DOM state. No `assert(true)`, no "did not throw" as the only check where a value is known, no expected values copied from the implementation, no assertion only that a mock was called (unless the call is the behavior).
- Cover: the new or broken case, empty and missing input, boundaries, hostile input where input is untrusted (markup, path traversal, option-looking arguments), and one nearby case that must not change.
- **Round trip** for every path that reads and writes user data: write, read back, compare byte for byte (with BOM, CRLF, non-ASCII, no trailing newline, where they apply).
- Tests check what the code **must** do per the task and the project's documents, not what it does now.

## Temp repositories and stubs (when the project drives git or a service)

- Git: create a repository in a temp directory, run real `git` in it, delete it afterwards; set the identity with `git config` **inside the temp repository only**; build history with small helpers; cover the awkward cases (empty repository, detached HEAD, rename, binary file, no trailing newline, a branch name that starts with `-`).
- Services: a local stub implementing the same protocol the code depends on; never the real service, and never a real repository other than the sandbox one the project names.

## Native / self-test blocks (when there is no test framework for the shell code)

A block that ends in `print("PASS: <behavior>")` after a `precondition` with a message, in a function called from the `--self-test` path (the call line is the only edit allowed in the main file). Temp directories only; clean up; no network. The test reviewer checks that a PASS line is never printed before the check runs.

## Reviewing tests

The `test-reviewer` checks: coverage of the task, tests changed to fit the code, fails-without-the-change, weak assertions, isolation, fixtures for each parsing shape, round trips. See `.agents/skills/test-reviewer/SKILL.md`.
