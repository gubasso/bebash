# shellcheck shell=bash
: 'desc: shared bats setup for bebash tests'

_common_setup() {
  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'
  load 'test_helper/bats-file/load'

  # Hermetic git env: strip repo-local vars a pre-commit hook would export.
  local git_env_vars=()
  mapfile -t git_env_vars < <(git rev-parse --local-env-vars 2>/dev/null || :)
  ((${#git_env_vars[@]})) && unset "${git_env_vars[@]}"
  # Ignore the global and system git configuration: a hook that it declares,
  # such as a commit-msg check, would refuse the commits of a fixture repo.
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

  PATH="${BATS_TEST_DIRNAME}/../bin:$PATH"
}
