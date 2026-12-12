{ lib, stdenvNoCC, fetchurl }:

# OpenAI Codex CLI, from upstream's prebuilt, signed release package.
# (nixpkgs builds it from source but lags upstream, and T3 Code gates newer
# models on recent Codex versions.)
#
# The package holds bin/codex plus helpers it finds beside itself (exec server,
# code-mode host, a bundled rg, voice resources), so it stays together under
# libexec and bin/codex links to it there.
#
# To update: bump `version`, then
#   nix store prefetch-file https://github.com/openai/codex/releases/download/rust-v<version>/codex-package-aarch64-apple-darwin.tar.gz
stdenvNoCC.mkDerivation rec {
  pname = "codex";
  version = "0.177.3";

  src = fetchurl {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-package-aarch64-apple-darwin.tar.gz";
    hash = "sha256-XNf8R1K3+QQ/y78Abr47xzPHFx7lzb8Rb9Q98ZSblzY=";
  };

  sourceRoot = ".";

  # Prebuilt, signed binaries: don't strip or patch them.
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec $out/bin
    cp -R . $out/libexec/codex
    rm $out/libexec/codex/env-vars   # the builder's own file, from sourceRoot = "."
    ln -s $out/libexec/codex/bin/codex $out/bin/codex
    runHook postInstall
  '';

  meta = {
    description = "OpenAI's lightweight coding agent that runs in your terminal";
    homepage = "https://github.com/openai/codex";
    changelog = "https://github.com/openai/codex/releases/tag/rust-v${version}";
    license = lib.licenses.asl20;
    mainProgram = "codex";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
