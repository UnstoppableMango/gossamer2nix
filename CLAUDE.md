# gossamer2nix

Nix builder for [Gossamer](https://github.com/danpozmanter/gossamer) (Rust-flavored, Go-shaped lang, `.gos` files). In the spirit of `gomod2nix`. See [GOALS.md](./GOALS.md) for scope/non-goals.

**Status: early.** Nix builder side works. `gossamer2nix` CLI has a bare clap skeleton (`src/main.rs`, no logic) — deps-lock generation not implemented yet.

## Commands

```bash
nix build .#          # build (Makefile: make build)
nix flake check       # lint (Makefile: make check / make lint)
nix fmt               # format via treefmt, nixfmt (Makefile: make format / make fmt)
nix flake update       # update flake inputs (Makefile: make update)
```

`direnv` (`.envrc` → `use flake`) drops you into `devShells.default` (gnumake, gossamer, nixfmt, fenix-provided stable Rust toolchain).

## Architecture

- `flake.nix` — flake-parts based. Pulls in `mangopkgs` (github:unmango/pkgs) overlay for the `gossamer` package itself — nixpkgs upstream has no `gossamer` derivation yet. Also pulls in `fenix` (Rust toolchain) and `crane` (Cargo-in-Nix build orchestrator), used to build the `gossamer2nix` CLI itself (flake's `default` package).
- `Cargo.toml` / `src/main.rs` — the `gossamer2nix` CLI (clap-based). Skeleton only, no logic yet.
- `nix/default.nix` — exports `buildGossamerApplication` (via `pkgs.callPackage ./builder.nix { }`).
- `nix/builder.nix` — the actual builder: `stdenv.mkDerivation` wrapper running `gos build --release --out-dir dist`, installs everything from `dist/*` to `$out/bin`. Takes `gosBuildFlags` (extra args to `gos build`, e.g. `--target`, `--locked`). Accepts arbitrary passthrough attrs like `buildGoModule`-style builders.
- `nix/checks.nix` — flake checks; currently just `hello-app`, a smoke build via `gos new` scaffolding + `buildGossamerApplication`.
- `nix/rust.nix` — shared `craneLib` (toolchain-overridden). Used now to build the `gossamer2nix` CLI itself; also scaffolding for future `[rust-bindings]` (FFI) support (GOALS.md, docs/deps/DESIGN.md §4) — no Gossamer project declares that yet.

## Deps-lock design

- `docs/DEPS.md` — Gossamer's own dependency/lockfile/resolver model, read from upstream `gossamer-pkg`/`gossamer-cli` source (not upstream's own docs, which don't cover this).
- `docs/deps/` — 8 prior-art `*2nix` tools surveyed (gomod2nix, crate2nix, naersk, bun2nix, pnpm2nix, poetry2nix, pip2nix, zon2nix) + `DESIGN.md`, the synthesized `gossamer2nix` architecture proposal. **Read `DESIGN.md` before starting deps-lock/CLI implementation** — it already resolves the upstream path-only-deps gap via a manifest-patching shim (§3.3) and covers hash-compatibility per source kind (§2).

## Gotchas

- Binary cache: `unstoppablemango.cachix.org`, where unmango/pkgs pushes, configured in `flake.nix` `nixConfig` — needed to avoid rebuilding the `gossamer` toolchain itself from the overlay.
- No deps-lock generation yet, so `buildGossamerApplication` currently has no offline/sandboxed dependency fetching — that's the main planned feature (see GOALS.md), not yet real.
- x86_64-darwin dropped from supported systems (see commit history) — don't assume it works.
