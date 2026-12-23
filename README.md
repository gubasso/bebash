# bebash

A self-contained, XDG-friendly **Bash framework** — fish-style lazy-autoloaded
functions, a small generic `rc.d` startup lane, and a split human/machine output
layer — that **also** ships a small `bebash` management CLI. Install it as a Nix
package, and layer your own functions and config on top without forking.

> Status: implementation in progress. The [`docs/`](docs/) shelf is the
> specification that drives the runtime, CLI, package, and tests.

## Why

- **Sharp startup.** Functions, helpers, and libs are registered as cheap stubs
  and sourced on first use — startup stays O(1) regardless of how much ships.
- **Clean output.** `__ui_*` for humans (colored, TTY-aware), `__log_*` for
  machines (structured `key=value`, never colored), plain stdout for results.
- **Yours on top of ours.** A shipped, immutable base plus an XDG user overlay
  (`~/.config/bebash/`) where your functions and config **win** over the defaults.
- **Generic startup.** The shipped `rc.d` lane exposes bebash-managed commands on
  `PATH` and enables bash-only navigation conveniences (`autocd`, `direxpand`,
  `cdable_vars`) for interactive shells.

## Install

bebash installs as a Nix package
([ADR-0037](docs/decisions/ADR-0037-nix-package-replaces-the-install-script.md)).
Install it from the flake, or build `nix/package.nix` from a pin of this
repository in your host configuration:

```bash
nix profile install github:gubasso/bebash
```

```nix
bebash = pkgs.callPackage "${bebash-src}/nix/package.nix" { };
```

The package puts `bebash` and the `bebash-cmd` command shim on your `PATH`, and
the payload in `lib/bebash/` of the package. It writes no file of yours.

### Shell integration (manual — one writer per file)

The package **never edits your `~/.bashrc`**: that is user-authored config
([ADR-0033](docs/decisions/ADR-0033-installer-never-mutates-user-shell-config.md)).
Wire it yourself, or let your config manager (Home Manager, stow, chezmoi) own
it. Add this near the **top** of your interactive shell rc, **before** your
personal config, so your settings override bebash defaults. `$BEBASH_PKG` is the
output path of the package:

```bash
[[ $- == *i* ]] && [[ -r "$BEBASH_PKG/lib/bebash/init.bash" ]] &&
  source "$BEBASH_PKG/lib/bebash/init.bash"
```

Open a new interactive shell and your functions are available. To run overlay
commands from non-interactive launchers, link each name to `bebash-cmd`. See
[docs/guides/installing-bebash.md](docs/guides/installing-bebash.md).

## Documentation

Everything lives in [`docs/`](docs/README.md), organized by
[Diátaxis](https://diataxis.fr/) reader need:

- **Understand** the design → [`docs/explanation/`](docs/explanation/architecture.md)
- **Do** a task → [`docs/guides/`](docs/guides/installing-bebash.md)
- **Look up** a spec → [`docs/reference/`](docs/reference/project-layout.md)
- **Why** a choice was made → [`docs/decisions/`](docs/README.md#decisions)

Coding agents: start at [`docs/AGENTS.md`](docs/AGENTS.md).

## Develop

[`host-requirements.toml`](host-requirements.toml) lists the tools that the host supplies. Each `just` recipe checks the ones it runs with `exobrain host-check` and halts where one is missing. The git hooks run through prek on the host. Install the missing tool on the host, then run the recipe again. [`docs/reference/tooling.md`](docs/reference/tooling.md) owns the rest of the development setup.

## License

See [LICENSE](LICENSE).
