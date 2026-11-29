{
  lib,
  stdenvNoCC,
  fetchurl,
}:

# Not built from source: upstream's flake compiles the Bun bundle plus a Rust
# native addon with crane, bun2nix and a pinned Rust toolchain. Repackage the
# notarized upstream macOS binary instead.
# Bump: take the version from
#   gh release list --repo can1357/oh-my-pi --limit 1
# then copy the omp-darwin-arm64 and omp-darwin-x64 lines from
#   https://github.com/can1357/oh-my-pi/releases/download/v${version}/SHA256SUMS.txt
# and convert each to SRI with
#   nix hash convert --hash-algo sha256 --from base16 --to sri <hex>
let
  version = "19.3.0";
  sources = {
    aarch64-darwin = {
      file = "omp-darwin-arm64";
      hash = "sha256-QnLr+1AZiZnF3ON4n0MdaA175Tyngqvj0I2o4YY2bYM=";
    };
    x86_64-darwin = {
      file = "omp-darwin-x64";
      hash = "sha256-X/lfK9o3mMHC40HysgHKnVqHqae0CFrf2tHJo7lZMB0=";
    };
  };

  srcInfo =
    sources.${stdenvNoCC.hostPlatform.system}
      or (throw "oh-my-pi: unsupported system ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "oh-my-pi";
  inherit version;

  src = fetchurl {
    url = "https://github.com/can1357/oh-my-pi/releases/download/v${version}/${srcInfo.file}";
    inherit (srcInfo) hash;
  };

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/omp
    runHook postInstall
  '';

  meta = {
    description = "Coding agent with the IDE wired in";
    homepage = "https://github.com/can1357/oh-my-pi";
    changelog = "https://github.com/can1357/oh-my-pi/blob/main/packages/coding-agent/CHANGELOG.md";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "omp";
    platforms = lib.attrNames sources;
  };
}
