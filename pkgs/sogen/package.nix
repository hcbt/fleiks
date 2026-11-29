{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchzip,
  cmake,
  ninja,
  python3,
  pkg-config,
  sdl3,
  pkgsCross,
  replaceVars,
  apple-sdk_15,
}:
let
  emulationRoot = fetchzip {
    url = "https://sogen.dev/root.zip";
    hash = "sha256-S7CqSovHuPVFx49l/JqRLqedX/8abWWEVR1iMM8wPvI=";
  };
  steamworks = fetchFromGitHub {
    owner = "ValveSoftware";
    repo = "Proton";
    rev = "5b89db940e0ebe3a137a6009a3589232fe084c09";
    hash = "sha256-VSxOPicISnyoN3v62OIztwX5gN6nD+qXPxqT2Xdnp94=";
  };
in
stdenv.mkDerivation {
  pname = "sogen";
  version = "0-unstable-2026-11-29";

  src = fetchFromGitHub {
    owner = "momo5502";
    repo = "sogen";
    rev = "3692eee6cb3ba3a955a5fc09da460c7c7321f336";
    fetchSubmodules = true;
    hash = "sha256-P/LxsTSsuG0ZmQ7atAK9z8bLYoRaw2kGQN/GAvQkERU=";
  };

  # FEX requires its git hash even when building an exported source tree.
  # Keep fex-version.patch in sync with the pinned deps/FEX submodule.
  patches = [
    ./install.patch
    ./fex-version.patch
    (replaceVars ./root-path.patch { sogenRoot = emulationRoot; })
    (replaceVars ./steam-headers.patch {
      mingwHeaders = pkgsCross.mingwW64.windows.mingw_w64_headers;
    })
  ];
  nativeBuildInputs = [
    cmake
    ninja
    (python3.withPackages (ps: [ ps.clang ]))
    pkg-config
  ];
  buildInputs = [
    sdl3
  ]
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    # The HVF backend reads HV_SYS_REG_ACTLR_EL1, which the default 14.4 SDK
    # does not declare. The sdk hook exports DEVELOPER_DIR for the newest SDK
    # in the inputs, so the compiler picks these headers over the wrapper's.
    apple-sdk_15
  ];
  # HVF ad-hoc signs with codesign, which lives in /usr/bin and is not on PATH.
  # Restore PATH afterwards so fixup keeps nix's find and cut.
  preBuild = ''
    export NIX_ORIG_PATH="$PATH"
    export PATH="/usr/bin:$PATH"
  '';
  postBuild = ''
    export PATH="$NIX_ORIG_PATH"
  '';
  cmakeFlags = [
    (lib.cmakeBool "SOGEN_BUILD_STATIC" true)
    (lib.cmakeBool "SOGEN_ENABLE_RUST_CODE" false)
    (lib.cmakeBool "SOGEN_ENABLE_STEAM" true)
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_STEAMWORKS_SNAPSHOTS" "${steamworks}")
    (lib.cmakeBool "SOGEN_ENABLE_LTO" false)
    (lib.cmakeBool "SOGEN_ENABLE_AVX2" false)
    (lib.cmakeBool "CMAKE_SKIP_INSTALL_ALL_DEPENDENCY" true)
  ];
  ninjaFlags = [ "analyzer" ];
  installTargets = [ "sogen-install" ];

  meta = {
    description = "Windows and Linux userspace emulator";
    homepage = "https://github.com/momo5502/sogen";
    license = lib.licenses.gpl2Only;
    mainProgram = "analyzer";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
}
