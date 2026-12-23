# Reference: Package layout

The files that `nix/package.nix` builds, and what a consumer of the package wires itself. Decisions:
[ADR-0037](../decisions/ADR-0037-nix-package-replaces-the-install-script.md),
[ADR-0025](../decisions/ADR-0025-real-fhs-bin-with-dual-layout-self-location.md),
[ADR-0033](../decisions/ADR-0033-installer-never-mutates-user-shell-config.md).

## Build

| Consumer                            | Expression                                                        |
| ----------------------------------- | ----------------------------------------------------------------- |
| This flake                          | `nix build .#bebash` or `just build` (`packages.default` is the same) |
| A pin of the repository as a source | `pkgs.callPackage "${src}/nix/package.nix" { }`                   |

The package version is the committed `VERSION` file. The build runs `scdoc` for the man page, and
an install check runs `bebash version` and `bebash path` from the output.

## Output

| Artifact            | Path in the output                                  |
| ------------------- | --------------------------------------------------- |
| `bebash` CLI        | `$out/bin/bebash`                                   |
| Command shim        | `$out/bin/bebash-cmd`                               |
| Payload             | `$out/lib/bebash/`                                  |
| Shell entry point   | `$out/lib/bebash/init.bash`                         |
| Headless entry point | `$out/lib/bebash/init-headless.bash`               |
| Shipped artifacts   | `$out/lib/bebash/artifacts/<command>/`              |
| Completion          | `$out/share/bash-completion/completions/bebash`     |
| Man page            | `$out/share/man/man1/bebash.1.gz`                   |

The payload holds `lib/`, `libexec/`, `functions/`, `rc.d/`, `templates/`, `man/bebash.1.scd`,
`man/bebash.1`, `artifacts/`, `init.bash`, `init-headless.bash`, `VERSION`, and `.shellcheckrc`.
`bin/bebash` and `bin/bebash-cmd` find the payload at `$bindir/../lib/bebash`. The fixup phase points
their shebangs at the bash of nixpkgs. The package wraps nothing: the framework runs in the
interactive shell of the user and calls the tools of that `PATH`.

## What the consumer wires

The package writes no file of the user. The consumer does two things.

1. Source the shell entry point near the top of the interactive shell rc, before personal
   configuration:

   ```bash
   [[ $- == *i* ]] && [[ -r "$BEBASH_PKG/lib/bebash/init.bash" ]] &&
     source "$BEBASH_PKG/lib/bebash/init.bash"
   ```

   `$BEBASH_PKG` stands for the output path of the package. `init.bash` then reads the overlay at
   `${XDG_CONFIG_HOME:-$HOME/.config}/bebash/config.bash`.

2. Link each overlay command name to the shim, for every executable file in
   `$BEBASH_DATA_DIR/commands/`:

   ```text
   ~/.local/bin/<name> -> $BEBASH_PKG/bin/bebash-cmd
   ```

   `bebash-cmd` keeps the name of the link, finds the payload through the link, sources
   `init-headless.bash`, and runs `$BEBASH_DATA_DIR/commands/<name>`. `bebash link-commands` writes
   the same links next to `bebash-cmd`, so it works only where that folder is writable. The store
   folder `$out/bin` is read-only.

## Run from a clone

`bin/bebash` and `bin/bebash-cmd` also find the payload at `$bindir/..`, so a clone runs with no
build. Source `<clone>/init.bash` from the shell rc to use the framework from the working tree.
