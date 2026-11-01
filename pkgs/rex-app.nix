{ lib, stdenvNoCC, fetchurl, undmg }:

# Rex.app (terminal client + bundled local server) from Superlogical's DMG.
#
# To update: find the current versioned DMG behind the "latest" link, then prefetch it:
#   curl -sI https://blob.superlogical.com/download/rex-app/stable/latest.dmg | grep -i location
#   nix store prefetch-file <that url>
stdenvNoCC.mkDerivation rec {
  pname = "rex-app";
  version = "1.0.0";
  build = "2275";

  src = fetchurl {
    url = "https://dl.superlogical.com/public/rex-app/stable/Rex-${version}-${build}.dmg";
    hash = "sha256-bDkZ7sG1zKglqY/LvMSTadlmOuCRzz7IHbShTUCkbb0=";
  };

  nativeBuildInputs = [ undmg ];
  sourceRoot = ".";

  # Pre-built, signed + notarized app bundle: don't touch it
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications
    cp -R Rex.app $out/Applications/
    runHook postInstall
  '';

  meta = {
    description = "Rex terminal and multiplexer by Superlogical";
    homepage = "https://www.superlogical.com/rex";
    license = lib.licenses.unfree;
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
