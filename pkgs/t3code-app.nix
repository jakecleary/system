{ lib, stdenvNoCC, fetchurl, unzip }:

# T3 Code desktop app, "T3 Code (Beta).app", from upstream's signed release zip.
# (The `t3` CLI/server is ./t3code.nix.)
#
# It lives in the read-only nix store, so its in-app updater can't apply
# updates; bump this file instead (keep it in step with ./t3code.nix):
#   nix store prefetch-file https://github.com/pingdotgg/t3code/releases/download/v<version>/T3-Code-<version>-arm64.zip
stdenvNoCC.mkDerivation rec {
  pname = "t3code-app";
  version = "0.1.16";

  src = fetchurl {
    url = "https://github.com/pingdotgg/t3code/releases/download/v${version}/T3-Code-${version}-arm64.zip";
    hash = "sha256-hypai4NJwdynX6T8HgPsDqETpNqlvXjlBPzxNSSNmRo=";
  };

  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";

  # Pre-built, signed + notarized app bundle: don't touch it
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications
    cp -R "T3 Code (Beta).app" $out/Applications/
    runHook postInstall
  '';

  meta = {
    description = "Minimal web GUI for coding agents (desktop app)";
    homepage = "https://t3.codes";
    changelog = "https://github.com/pingdotgg/t3code/releases/tag/v${version}";
    license = lib.licenses.mit;
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
