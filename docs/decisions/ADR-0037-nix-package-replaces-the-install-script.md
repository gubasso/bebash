# ADR-0037: The Nix package replaces the install script

## Context and Problem Statement

`just install` ran `install.sh`, which copied the payload into `~/.local/lib/bebash/`, wrote the CLI
into `~/.local/bin`, and kept a manifest of every written path for `uninstall.sh`. The maintainer
installs bebash with a declarative host configuration. A script that writes into a `PATH` folder
competes with that configuration for the same files, and the configuration cannot pin or roll back
what the script wrote.

## Considered Options

- Keep `install.sh` beside a Nix package.
- Ship only a Nix package, `nix/package.nix`, and remove the install scripts.
- Ship no package, and let each host copy the tree.

## Decision Outcome

Chosen option: **ship only a Nix package** — one writer owns the installed files, and that writer
can pin, update, and roll back each version.

`nix/package.nix` is a `callPackage` expression. The flake exposes it as `packages.default`. A
consumer can also pin the repository as a plain source and build the same file with
`pkgs.callPackage "${src}/nix/package.nix" { }`. The package keeps the FHS layout of
[ADR-0025](ADR-0025-real-fhs-bin-with-dual-layout-self-location.md): `bin/bebash` and
`bin/bebash-cmd` in `$out/bin`, and the payload in `$out/lib/bebash`.

The package writes no file of the user. The consumer sources `$out/lib/bebash/init.bash` from the
shell rc, as [ADR-0033](ADR-0033-installer-never-mutates-user-shell-config.md) requires. The
consumer also links each overlay command name to `$out/bin/bebash-cmd`, because the store folder
`$out/bin` is read-only and `bebash link-commands` cannot write there.

The repository keeps no recipe that installs into a `PATH` folder. `install.sh`,
`install-common.sh`, `uninstall.sh`, the install manifest, and the `install` and `uninstall`
recipes are gone.

## Consequences

- Good: an install is reproducible, and a rollback is one generation switch.
- Good: the manifest, its whitelist, and the stale-file reconciler leave the code base.
- Bad: a host without Nix has no supported install. It can still source `init.bash` from a clone.
- Bad: the consumer owns the command links that `bebash link-commands` wrote before.

## Status

Accepted — supersedes [ADR-0004](ADR-0004-install-with-just-and-install-sh.md). Enacted by
`nix/package.nix` and `flake.nix`.
