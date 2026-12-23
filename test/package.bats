# bats file_tags=integration

# The package that nix/package.nix builds. setup_file builds it once per run;
# the Nix store keeps the output, so later runs reuse it.

setup_file() {
  REPO_ROOT=$(cd "$BATS_TEST_DIRNAME/.." && pwd)
  PKG=$(cd "$REPO_ROOT" && nix build --no-link --print-out-paths .#bebash)
  export REPO_ROOT PKG
}

setup() {
  load 'test_helper/common-setup'
  _common_setup

  SANDBOX=$(mktemp -d)
  export HOME="$SANDBOX/home"
  export XDG_CONFIG_HOME="$SANDBOX/config"
  export XDG_DATA_HOME="$SANDBOX/data"
  export XDG_STATE_HOME="$SANDBOX/state"
  mkdir -p "$HOME" "$XDG_DATA_HOME/bebash/commands"
  unset BEBASH_LIB BEBASH_CONFIG_DIR BEBASH_DATA_DIR
}

teardown() {
  rm -rf "$SANDBOX"
}

@test "package holds the CLI, the shim, the payload, completion, and man page" {
  assert_file_executable "$PKG/bin/bebash"
  assert_file_executable "$PKG/bin/bebash-cmd"
  assert_file_exists "$PKG/lib/bebash/init.bash"
  assert_file_exists "$PKG/lib/bebash/init-headless.bash"
  assert_file_exists "$PKG/lib/bebash/lib/core.bash"
  assert_file_exists "$PKG/lib/bebash/rc.d/15-commands-path.bash"
  assert_file_exists "$PKG/lib/bebash/artifacts/git-branch-protection/rulesets/master.json"
  assert_file_exists "$PKG/lib/bebash/man/bebash.1.scd"
  assert_file_exists "$PKG/share/bash-completion/completions/bebash"
  assert_file_exists "$PKG/share/man/man1/bebash.1.gz"
  [[ "$(cat "$PKG/lib/bebash/VERSION")" == "$(cat "$REPO_ROOT/VERSION")" ]]
}

@test "packaged CLI self-locates its library root with BEBASH_LIB unset" {
  run "$PKG/bin/bebash" path
  assert_success
  assert_line "payload=$PKG/lib/bebash"
}

@test "a link to the packaged shim runs the overlay command of its name" {
  printf '#!/usr/bin/env bash\nprintf "ran %%s lib=%%s\\n" "$*" "$BEBASH_LIB"\n' \
    >"$XDG_DATA_HOME/bebash/commands/hello"
  chmod +x "$XDG_DATA_HOME/bebash/commands/hello"
  mkdir -p "$HOME/.local/bin"
  ln -s "$PKG/bin/bebash-cmd" "$HOME/.local/bin/hello"

  run "$HOME/.local/bin/hello" one
  assert_success
  assert_output "ran one lib=$PKG/lib/bebash"
}

@test "packaged init.bash loads the shipped functions" {
  run bash --norc --noprofile -ic "source '$PKG/lib/bebash/init.bash' && type -t git-branch-sync"
  assert_success
  assert_line "function"
}
