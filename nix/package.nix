# The one package expression of bebash. The flake builds it with
# `pkgs.callPackage`, and a consumer such as a home-manager configuration
# builds the same file from a pin of this repository, with its own nixpkgs:
#
#   pkgs.callPackage "${src}/nix/package.nix" { }
#
# The package uses the FHS layout that bin/bebash and bin/bebash-cmd find on
# their own: the CLI and the command shim in bin/, and the payload in
# lib/bebash/, which init.bash heads. The shell of the user sources
# $out/lib/bebash/init.bash. The package changes no file of the user: the
# consumer wires the shell, and links each overlay command name to
# $out/bin/bebash-cmd (docs/guides/installing-bebash.md).
#
# The framework runs inside the interactive shell of the user, so it calls the
# tools of that shell's PATH, and the package wraps nothing.
{
  lib,
  stdenvNoCC,
  installShellFiles,
  # The fixup phase points the shebangs of bin/ at this bash.
  bash,
  # Builds man/bebash.1 from its scdoc source.
  scdoc,
}:
stdenvNoCC.mkDerivation {
  pname = "bebash";
  version = lib.fileContents ../VERSION;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../bin
      ../lib
      ../libexec
      ../functions
      ../rc.d
      ../templates
      ../man/bebash.1.scd
      ../artifacts
      ../completions
      ../init.bash
      ../init-headless.bash
      ../VERSION
      ../.shellcheckrc
    ];
  };

  nativeBuildInputs = [
    installShellFiles
    scdoc
  ];
  buildInputs = [ bash ];

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild
    scdoc < man/bebash.1.scd > man/bebash.1
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/bebash
    cp -r lib libexec functions rc.d templates man artifacts \
      init.bash init-headless.bash VERSION .shellcheckrc $out/lib/bebash/
    install -Dm0755 bin/bebash $out/bin/bebash
    install -Dm0755 bin/bebash-cmd $out/bin/bebash-cmd
    installShellCompletion --bash --name bebash completions/bebash.bash
    installManPage man/bebash.1
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    HOME=$TMPDIR $out/bin/bebash version
    HOME=$TMPDIR $out/bin/bebash path >/dev/null
    runHook postInstallCheck
  '';

  meta = {
    description = "XDG-friendly Bash framework of lazy-loaded functions, with a management CLI";
    homepage = "https://github.com/gubasso/bebash";
    license = lib.licenses.mit;
    mainProgram = "bebash";
    platforms = lib.platforms.unix;
  };
}
