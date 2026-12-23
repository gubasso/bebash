# Guide: Installing bebash

Get bebash onto a machine and wire it into your shell. bebash installs as a Nix package
([ADR-0037](../decisions/ADR-0037-nix-package-replaces-the-install-script.md)). For the exact files of
the package, see [../reference/package-layout.md](../reference/package-layout.md).

## Prerequisites

- Nix with flakes, or a Nix configuration that can pin a source, such as Home Manager.
- `bash` 4.4 or later in your interactive shell. The framework uses `inherit_errexit` and
  associative arrays.
- Optional tools (`fzf`, `scdoc`, `git-cliff`) enable extra features. Each feature checks for its
  tool, and works without it at a reduced level.

## Install

Pick one of the two forms.

1. From the flake, into your profile:

   ```bash
   nix profile install github:gubasso/bebash
   ```

2. From a host configuration that pins this repository as a plain source (`flake = false`):

   ```nix
   bebash = pkgs.callPackage "${bebash-src}/nix/package.nix" { };
   ```

   Add `bebash` to `home.packages` or to `environment.systemPackages`. To get the latest version,
   update the pin.

Both forms put `bebash` and `bebash-cmd` on your `PATH`.

## Shell wiring

The package never edits your shell rc. `~/.bashrc` is user-authored configuration, and one writer
owns each file ([ADR-0033](../decisions/ADR-0033-installer-never-mutates-user-shell-config.md)).
Add the source line yourself, or let your configuration manager own it, for example with
`programs.bash.initExtra` in Home Manager. Put it near the top of your interactive shell rc, before
your personal configuration, so your own settings can override the bebash defaults:

```bash
[[ $- == *i* ]] && [[ -r "$BEBASH_PKG/lib/bebash/init.bash" ]] &&
  source "$BEBASH_PKG/lib/bebash/init.bash"
```

Replace `$BEBASH_PKG` with the output path of the package. In a Nix expression, that is
`${bebash}`. In a profile install, it is `$HOME/.nix-profile`. The `[[ $- == *i* ]]` guard keeps
non-interactive shells fast. The `-r` guard makes the line inert after you remove bebash.

## Overlay commands on PATH

Each executable file in `$BEBASH_DATA_DIR/commands/` can run as its own command through the
`bebash-cmd` shim. Link each name to the shim in your configuration, for example in Home Manager:

```nix
home.file.".local/bin/ssh-load".source = "${bebash}/bin/bebash-cmd";
```

`bebash link-commands` writes the same links next to `bebash-cmd`. That folder is read-only in the
Nix store, so a Nix install links the commands in its configuration instead.

## Activate

Open a new interactive shell. Then run:

```bash
bebash doctor      # health check: paths, versions, overlay status
bebash list        # list available functions with their descriptions
git-branch-sync -h # any shipped function is now available
```

## Set up your overlay (optional)

Scaffold your personal layer at `~/.config/bebash/`:

```bash
bebash init --non-interactive
```

Then add your own functions and configuration as described in
[creating-a-user-overlay.md](creating-a-user-overlay.md).

## Uninstall

Remove the package from your profile or your configuration, then remove the source line and the
command links. Your overlay at `~/.config/bebash/` and `~/.local/share/bebash/` stays.

`dots` is now maintained as a standalone project for dotfiles management; bebash no longer installs it.
