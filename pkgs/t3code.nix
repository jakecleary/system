{ lib, stdenvNoCC, fetchurl, makeBinaryWrapper }:

# T3 Code `t3` CLI + headless server, from upstream's prebuilt release tarball.
# (nixpkgs builds it from source but lags upstream.)
#
# The tarball holds a signed single-file `t3` executable plus the web client,
# native node modules and resource monitor it loads from beside itself, so it
# stays together under libexec and bin/t3 execs it there.
#
# To update: bump `version`, then take the darwin-arm64 line from the release's
# SHA256SUMS and convert it:
#   gh release download v<version> -R pingdotgg/t3code -p SHA256SUMS -O - | grep darwin-arm64
#   nix hash convert --hash-algo sha256 --to sri <hex>
stdenvNoCC.mkDerivation rec {
  pname = "t3code";
  version = "0.1.16";

  src = fetchurl {
    url = "https://github.com/pingdotgg/t3code/releases/download/v${version}/t3-${version}-darwin-arm64.tar.gz";
    hash = "sha256-qctVo5yY59E16WbtzMIioIx926I8lQ5nMKPgRe/XFLE=";
  };

  nativeBuildInputs = [ makeBinaryWrapper ];

  # Prebuilt, signed binary: don't strip or patch it.
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/libexec $out/bin
    cp -R . $out/libexec/t3code

    # Telemetry is opt-out upstream; default it off like nixpkgs does.
    # `t3 update` can't write to the store; bump this file instead.
    makeWrapper $out/libexec/t3code/t3 $out/bin/t3 \
      --set-default T3CODE_TELEMETRY_ENABLED false

    export HOME=$TMPDIR
    for shell in bash fish zsh; do
      mkdir -p $out/share/completions
      $out/bin/t3 --completions $shell > $out/share/completions/t3.$shell
    done
    install -Dm444 $out/share/completions/t3.bash $out/share/bash-completion/completions/t3
    install -Dm444 $out/share/completions/t3.fish $out/share/fish/vendor_completions.d/t3.fish
    install -Dm444 $out/share/completions/t3.zsh $out/share/zsh/site-functions/_t3
    rm -r $out/share/completions

    runHook postInstall
  '';

  meta = {
    description = "Minimal web GUI for coding agents (t3 CLI and server)";
    homepage = "https://t3.codes";
    changelog = "https://github.com/pingdotgg/t3code/releases/tag/v${version}";
    license = lib.licenses.mit;
    mainProgram = "t3";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
