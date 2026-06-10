# Winamax for NixOS

A Nix flake that packages the **Winamax Poker** client (an Electron application
shipped by Winamax as a Debian/Ubuntu `.deb`) so it runs cleanly on **NixOS**.

> This repository does **not** contain Winamax. It only contains a Nix recipe
> that downloads the **official** `.deb` from `dl.winamax.fr` at build time.
> Winamax is **proprietary** software, (c) Winamax. This project is not
> affiliated with or endorsed by Winamax. The MIT license below covers only the
> Nix expressions, not the packaged software.

## Why this package?

On Debian/Ubuntu you install Winamax with `apt install ./winamax-x.x.x.deb`.
That does not work on NixOS: Debian binaries look for their dynamic linker at
`/lib64/ld-linux-x86-64.so.2` and their libraries under `/usr/lib`, paths that
do not exist on NixOS (everything lives in `/nix/store`). This flake fixes that.

## Quick start

With flakes enabled (`nix-command flakes`):

```bash
# Run without installing
nix run github:timotheicorneille/winamax-nix

# Build only
nix build github:timotheicorneille/winamax-nix
```

Locally (from a clone):

```bash
nix run .            # run
nix build .#winamax  # build -> ./result/bin/winamax
```

Winamax is unfree, so allow unfree packages
(`nixpkgs.config.allowUnfree = true`, or `NIXPKGS_ALLOW_UNFREE=1` with
`nix run --impure`).

## Permanent installation

### A. Declarative, classic NixOS config (channels)

In `/etc/nixos/configuration.nix`:

```nix
nixpkgs.config.allowUnfree = true;

environment.systemPackages = with pkgs; [
  # ... your other packages ...
  (callPackage /path/to/winamax-nix/winamax.nix { })
];
```

Then `sudo nixos-rebuild switch`. The `winamax` command lands in `PATH` and the
icon shows up in the application menu.

### B. Declarative, flake-based config

```nix
# your system flake.nix
inputs.winamax.url = "github:timotheicorneille/winamax-nix";

# in the config:
environment.systemPackages = [ inputs.winamax.packages.x86_64-linux.default ];
```

### C. Imperative

```bash
nix profile install github:timotheicorneille/winamax-nix
```

## How it works

The recipe (`winamax.nix`) does the following:

1. `fetchurl` downloads the official `.deb` and verifies its SRI hash, making
   the build reproducible.
2. `dpkg-deb -x` extracts the `.deb`.
3. `autoPatchelfHook` rewrites, for every binary, the ELF interpreter (to the
   `ld-linux` in the Nix store) and the RPATH (to the libraries listed in
   `buildInputs`). A missing library fails the build by name, which is the
   signal to add it to `buildInputs`.
4. `makeWrapper` creates the `bin/winamax` entry point, setting
   `LD_LIBRARY_PATH` (for dlopen-loaded libraries and `/run/opengl-driver/lib`,
   the GPU driver).
5. `wrapGAppsHook3` wires up the GTK/GIO environment (themes, icons, schemas).

Sandbox: `--no-sandbox` is not passed. Chromium uses its unprivileged
user-namespace sandbox instead of the SUID `chrome-sandbox` (which cannot be
setuid inside the Nix store). If your kernel disables unprivileged user
namespaces, add `--add-flags "--no-sandbox"` to the wrapper.

## Updating to a new version

Done manually, from a residential (e.g. French) IP. Winamax's CDN returns HTTP
403 to many datacenter IP ranges, including some GitHub-hosted runners, so
CI-based auto-updates are not reliable here.

1. Find the latest version. There is no version index, and the numbers are not
   contiguous (e.g. `3.1.1` is absent but `3.1.2` exists), so probe the download
   URL directly until you get a `200`:

   ```bash
   curl -sI https://dl.winamax.fr/client/electron/linux/all/winamax-3.1.2.deb
   ```

2. Get the SRI hash of the new `.deb`:

   ```bash
   nix store prefetch-file --hash-type sha256 \
     https://dl.winamax.fr/client/electron/linux/all/winamax-3.1.2.deb
   ```

3. Put those values into `version` and `hash` in `winamax.nix`.
4. Verify it builds: `nix build && test -x result/bin/winamax`.

## Layout

| File          | Purpose                                          |
|---------------|--------------------------------------------------|
| `flake.nix`   | exposes the package, pins nixpkgs, allows unfree |
| `winamax.nix` | the derivation                                   |
| `flake.lock`  | exact input versions (reproducibility)           |

## License

Packaging code under [MIT](./LICENSE). Winamax remains the property of Winamax.
