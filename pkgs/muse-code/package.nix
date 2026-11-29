{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:

let
  # Bump: GET https://api.meta.ai/muse-code/channels/muse-stable
  # then GET that manifest_url and copy artifacts.<platform>.checksum.
  version = "1.4.25-R9361.1";
  sources = {
    aarch64-darwin = {
      file = "muse-aarch64-macos";
      hash = "sha256-2PruyLOiUHEl2X8aea4YeB0lTozTdvJlMVh/tuBDwn0=";
    };
    x86_64-darwin = {
      file = "muse-x86-macos";
      hash = "sha256-+wLiSxSVjq2SMlVQ9N/vkUu0xJa2xQRYjpDB5W+xZrA=";
    };
    aarch64-linux = {
      file = "muse-aarch64-linux";
      hash = "sha256-j+CJEV7xN4efykaYbVXt8Y1dOrnP22RBxn6dGAe0EIo=";
    };
    x86_64-linux = {
      file = "muse-x86-linux";
      hash = "sha256-wbco+5cyUDxeGGnjrS8sm9tbJjj7TPOY1uLEaqbY+Uo=";
    };
  };

  srcInfo =
    sources.${stdenv.hostPlatform.system}
      or (throw "muse-code: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "muse-code";
  inherit version;

  src = fetchurl {
    name = "muse-${version}";
    url = "https://lookaside.facebook.com/lookaside/muse/download/?channel=muse&version=${version}&file=${srcInfo.file}";
    inherit (srcInfo) hash;
  };

  dontUnpack = true;
  dontStrip = true;

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/muse
    runHook postInstall
  '';

  meta = {
    description = "Meta's terminal coding agent";
    homepage = "https://dev.meta.ai/docs/muse-code";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "muse";
    platforms = lib.attrNames sources;
  };
}
