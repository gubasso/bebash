# Reference: Testing

How bebash is tested: [bats-core](https://github.com/bats-core/bats-core) with the
support/assert/file helper libraries and a hermetic git environment.

## Layout

```text
test/
├── test_helper/
│   ├── bats-support/        # vendored
│   ├── bats-assert/         # vendored
│   ├── bats-file/           # vendored
│   └── common-setup.bash
├── fn_<name>.bats           # library-function tests
├── cmd_<name>.bats          # CLI-subcommand tests
└── package.bats             # integration: the built Nix package
```

Naming distinguishes the two surfaces: `fn_*` exercises `functions/`,
`cmd_*` exercises the `bebash` CLI. One test file per public function/command.
`package.bats` carries `# bats file_tags=integration`, so it runs at pre-push
only. It builds `nix/package.nix` and runs the CLI, the shim, and `init.bash`
from the output.

## `common-setup.bash`

```bash
_common_setup() {
  load 'bats-support/load'
  load 'bats-assert/load'
  load 'bats-file/load'

  # Hermetic git env: strip repo-local vars a pre-commit hook would export.
  local git_env_vars=()
  mapfile -t git_env_vars < <(git rev-parse --local-env-vars 2>/dev/null || :)
  ((${#git_env_vars[@]})) && unset "${git_env_vars[@]}"
  # Ignore the global and system git configuration: a hook that it declares,
  # such as a commit-msg check, would refuse the commits of a fixture repo.
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

  PATH="${BATS_TEST_DIRNAME}/../bin:$PATH"
}
```

The git-env sanitization is essential: git hooks export `GIT_DIR`,
`GIT_INDEX_FILE`, etc. into the hook process, which otherwise leak into tests run
from pre-commit and make them fail. `git rev-parse --local-env-vars` is git's own
authoritative list. The global and system git configuration can declare hooks
too, so the setup ignores both.

## A test

```bash
setup() {
  load 'test_helper/common-setup'
  _common_setup
}

@test "git-branch-sync -h prints usage and exits 0" {
  run git-branch-sync -h
  assert_success
  assert_output --partial 'usage:'
}
```

## What to cover per function

- `-h/--help` prints usage, exits `0`.
- The happy path produces the expected stdout result.
- An error path returns a specific non-zero code ([exit-codes.md](exit-codes.md)).
- If it prompts, non-interactive-without-`--yes` fails loudly (return `2`), and
  `--yes` proceeds.

## Running

Via `just`, which runs the hook stages through prek:

```bash
just lint         # pre-commit stage: every lint hook + unit tests
just test         # pre-push stage: integration + whole suite on bash 4.4/5.0/5.2
```

The pre-push hook `test-bash-versions` runs the whole suite under bash `4.4`,
`5.0`, and `5.2`. CI runs the same two stages.
See [tooling.md](tooling.md#hook-stages-and-ci).
