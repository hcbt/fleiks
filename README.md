# fleiks

[![ci](https://github.com/hcbt/fleiks/actions/workflows/ci.yml/badge.svg)](https://github.com/hcbt/fleiks/actions/workflows/ci.yml)

Nix packages that are not in nixpkgs, or not the build we want. One directory per
package under `pkgs/`. The flake exports `overlays.default` and
`packages.<system>.<name>`.

```sh
nix run github:hcbt/fleiks#airjack -- --help
nix run github:hcbt/fleiks#airsnare -- --help
nix run github:hcbt/fleiks#buzz
nix run github:hcbt/fleiks#cdj3k-emu -- --help
nix run github:hcbt/fleiks#muse-code -- --version
nix run github:hcbt/fleiks#oh-my-pi -- --version
nix run github:hcbt/fleiks#rekordbox
nix run github:hcbt/fleiks#rbxport
nix run github:hcbt/fleiks#sogen -- --help
nix run github:hcbt/fleiks#steam
nix run github:hcbt/fleiks#xirp
```

## Packages

| Attribute   | Program     | Notes                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| ----------- | ----------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `airjack`   | `airjack`   | macOS Wi-Fi security testing: scan, capture WPA/WPA2 handshakes, crack with hashcat. MIT. Darwin only. Bundles AirSnare and hcxtools; zizzania remains an optional external backend.                                                                                                                                                                                                                                                                                                                                  |
| `airsnare`  | `airsnare`  | WPA handshake capture backend with deauthentication. MIT. Darwin only.                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| `buzz`      | `buzz`      | Offline audio transcription with Whisper. MIT. Upstream macOS dmg (APFS, unpacked with 7zz); source build needs Python packages missing from nixpkgs. Darwin only.                                                                                                                                                                                                                                                                                                                                                    |
| `cdj3k-emu` | `cdj3k-emu` | Pioneer CDJ-3000/3000X/1500X emulator: stock firmware in QEMU with emulated controls, USB and Pro DJ Link. MIT/Apache-2.0. Universal notarized dmg; needs your own firmware `.UPD` and key. The built-in updater cannot replace a Nix store bundle: update through Nix. Run it through `cdj3k-emu`/`nix run`: upstream reopens its kernel copy for writing, and a store bundle is 0444, so the wrapper stages a writable copy of `Resources` in `~/Library/Caches/cdj3k-emu` and sets `CDJ3K_RESOURCES`. Darwin only. |
| `muse-code` | `muse`      | Meta Muse Code CLI. Unfree native binary.                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| `oh-my-pi`  | `omp`       | OMP coding agent. MIT. Notarized upstream macOS binary; the source build needs bun2nix and a pinned Rust toolchain. Darwin arm64 only.                                                                                                                                                                                                                                                                                                                                                                                |
| `rekordbox` | `rekordbox` | Pioneer DJ rekordbox. Unfree. Official pkg payload; only the .app is kept, so the bundle's updater cannot replace it. Darwin only.                                                                                                                                                                                                                                                                                                                                                                                    |
| `rbxport`   | `rbxport`   | Rekordbox-compatible DJ library manager with USB export and PRO DJ LINK. GPL-2.0-or-later. Official notarized dmg. The built-in updater cannot replace a Nix store bundle: turn off Download updates in Preferences and update through Nix. Darwin only.                                                                                                                                                                                                                                                              |
| `sogen`     | `analyzer`  | Windows and Linux userspace emulator with GDB support. GPL-2.0-only.                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `steam`     | `steam`     | Steam client for macOS, pre-patched for NotProton. Unfree bootstrap dmg; x86_64 binary (Rosetta on Apple Silicon), self-updates on first launch. Darwin only.                                                                                                                                                                                                                                                                                                                                                         |
| `xirp`      | `xirp`      | Spotify AI coding agent with Portal. Unfree Darwin dmg.                                                                                                                                                                                                                                                                                                                                                                                                                                                               |

UTM is nixpkgs 5.0.8, so this overlay no longer replaces it.

The steam bundle is pre-patched for NotProton at build time (notproton.dylib
is taken from the NotProton release zip and copied into Contents/MacOS;
DYLD_INSERT_LIBRARIES is injected via `LSEnvironment`, ad-hoc re-signed).
The insert path is pinned to `/Applications/Nix Apps/Steam.app`, where
nix-darwin installs it and where NotProton looks for it; NotProton
recognises the pre-patched state and never writes to the read-only bundle.
Launching the store copy via `bin/steam` also works: the updater relocates
to `~/Library/Application Support/Steam` instead of rewriting the bundle.

Sogen is built from a pinned source commit with SDL3 and the Steam bridge enabled.
Steamworks headers are pinned from Valve's Proton repository and the bridge is
generated during the build. The optional Rust (Icicle) backend and Python bindings
are disabled. Windows emulation requires a separate emulation root; see the
[upstream setup guide](https://github.com/momo5502/sogen/wiki).

```sh
nix run github:hcbt/fleiks#sogen -- -e /path/to/root /path/to/program.exe
EMULATOR_LINUX=1 nix run github:hcbt/fleiks#sogen -- --root /path/to/root /path/to/program
```

The Steam bridge needs a running host Steam client, the guest Steam shim in your
emulation root, and the game's `SteamAppId` set on both the host and guest. See
[upstream Steam setup](https://github.com/momo5502/sogen/blob/main/docs/steam-bridge.md#running-a-real-game).

On macOS, do not run `grab-registry.bat`: that script captures a Windows host's
registry and is only needed when building a root on Windows. The Nix package
already includes the published root, so use the literal `root` path:

```sh
nix run github:hcbt/fleiks#sogen -- \
  -e root c:/test-sample.exe
```

The package fetches the published root from `sogen.dev` and maps `-e root` to
that store path. It includes `api-set.bin`, the registry hives, Windows system
DLLs, and both `steamclient.dll` and `steamclient64.dll` under `root/filesys/c/steam`.
The macOS host bridge loads Steam from its standard location. Set
`SOGEN_STEAMCLIENT` if Steam is installed elsewhere, and set `SteamAppId` to the
game's real app ID before launching it.

## Flake

Pin the input and follow your nixpkgs:

```nix
{
  inputs.fleiks = {
    url = "github:hcbt/fleiks";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

Apply the overlay so the packages show up on `pkgs`. Unfree packages need
`allowUnfree`.

```nix
{
  nixpkgs = {
    overlays = [ inputs.fleiks.overlays.default ];
    config.allowUnfree = true;
  };

  environment.systemPackages = [
    pkgs.muse-code
    pkgs.oh-my-pi
    pkgs.rbxport
    pkgs.steam
    pkgs.xirp
  ];
  # home.packages = [ pkgs.muse-code pkgs.oh-my-pi pkgs.rbxport pkgs.steam pkgs.xirp ];
}
```

Without an overlay, take the flake package directly:

```nix
inputs.fleiks.packages.${pkgs.stdenv.hostPlatform.system}.muse-code
# or .oh-my-pi / .rbxport / .steam / .xirp
```

## Development

This repo uses the flake directly. `nix develop` gives `git`, `gh`,
`curl`, `nix`, `treefmt` (`nixfmt` + `prettier`), and the lint tools. `nix fmt`
formats Nix, Markdown, YAML, and JSON; `flake.lock` is excluded.

## Checks

`nix flake check` runs `treefmt` and `pre-commit` on the systems the flake
supports. `treefmt` checks formatting; `pre-commit` runs `statix`, `deadnix`,
`actionlint`, `yamllint`, `markdownlint-cli2`, and `typos`. GitHub Actions runs
the same check on `ubuntu-latest` and evaluates every supported system with
`--all-systems --no-build`.
