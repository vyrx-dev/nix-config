# NixOS performance and cleanup handoff

Measured 30 December 2026 on `nixos-btw`, x86_64 Linux, 12 logical CPUs, 15 GiB RAM, 16 GiB swap. The working tree already contained staged changes and a newer unstaged lock. The baseline was the on-disk configuration and running generation 78, **not Git HEAD**. The package set stays at nixpkgs [c4761e9](https://github.com/NixOS/nixpkgs/tree/c4761e97a7a1219b83355ea42658cecc5f6d9b40).

## Where to start

1. **For faster updates**, keep the changes below. Use `rebuild-nix` for ordinary config edits. Reserve `update-nix` for intentional dependency updates. Both aliases stage everything and switch, so review the worktree first. For testing, use the no-switch commands below.
2. **For space**, review Steam installations, Docker build cache and unused fonts first. Go and npm caches are big, but clearing hot caches slows the next build. There were about 52 GiB free on a 460 GiB filesystem.
3. **For a responsive desktop**, compare EasyEffects enabled versus bypassed with the same audio, then measure chat clients and open desktop agents. If updates interfere with work, try the per-command build limits below before setting global limits.
4. Keep a working rollback generation. No generations, apps, user data, games, credentials or caches were deleted. The new configuration was built without switching or staging. No new cache keys were added.

## What changed and why

| Component | Previous cost on this machine | Decision and evidence |
|---|---|---|
| OBS Studio 33.0.3 | 20m13s compile, 4m45s install, 46s fixup | Removed the global override in `modules/nixos/packages.nix`. It fixed a real driver lookup problem but changed the derivation for the entire app. The pinned [package](https://github.com/NixOS/nixpkgs/blob/c4761e97a7a1219b83355ea42658cecc5f6d9b40/pkgs/by-name/ob/obs-studio/package.nix) uses autoAddDriverRunpath. The signed cache build had the driver path on both probe executables. Its probe matched the patched version even with LD_LIBRARY_PATH unset. H.264 and HEVC passed, AV1 was unavailable on both. |
| AI Usage Bar 1.64.0 | 9m compile, 22m55s checks, 1m06s unpack | The upstream flake isolated it from system updates but compiled Rust whenever its own input changed. No package in this pin. `modules/home-manager/ai-usagebar.nix` now patches the two [upstream release binaries](https://github.com/akitaonrails/ai-usagebar/releases/tag/v1.64.0) for NixOS, with the original runtime tools, sample config, docs and license. The release tag resolves to the original locked commit a1c4991. Verified the archive against GitHub's SHA-256. This trusts upstream's build and drops the local test run. **Manual version and hash updates are now required.** |
| OpenScreen 2.5.0 | Headless FFmpeg 26m50s, regular FFmpeg 26m49s | The [nixpkgs version](https://github.com/NixOS/nixpkgs/blob/c4761e97a7a1219b83355ea42658cecc5f6d9b40/pkgs/by-name/op/openscreen/package.nix) is 1.4.0 and evaluation fails on EOL Electron 41.10.7. Keep upstream. Its helpers need LGPL FFmpeg with OpenH264 and its waveform decoder requested another LGPL build. `modules/nixos/openscreen.nix` reuses the helpers' exact derivation for the CLI. One custom FFmpeg build remains. The AMD launcher and mouse access rules are unchanged. |
| Toofan | Small Go build, repeated when inputs changed | Replaced the extra flake and flake-parts with [pkgs.toofan](https://github.com/NixOS/nixpkgs/blob/c4761e97a7a1219b83355ea42658cecc5f6d9b40/pkgs/by-name/to/toofan/package.nix) in Home Manager. Same project, 2.4.1 to 2.4.2. Both binaries print “dev” for --version, so check the derivation. OBS and Toofan downloaded together from cache.nixos.org with local builds disabled, 36.5 MiB total. |
| Small cleanup | Maintenance only | Zen follows the main Home Manager input. Lock graph shrank from 13 nodes to 8 including root. Removed repeated scrcpy and android-tools declarations. `phone-webcam.nix` still installs both. Identical entries shared one build already. |

Timings are individual phase durations from retained local Nix logs matched to the live derivation graph. They can overlap, depend on contention and exclude phases without timings. **Do not add them to predict time saved.** The original warm dry run already had nothing to build. These changes target future cache misses.

### Verification and future maintenance

The full no-link build and flake check passed. The final dry run had no outstanding work. The runtime closure fell from **2,975 paths / 36,808 MiB to 2,883 paths / 36,565 MiB**, about **243 MiB smaller**. This is a logical reduction. Old generations and store deduplication affect actual disk use. The built output at review time was `/nix/store/wzgsvm0yrhgcbdfl5ri0gid1fzxd0nrk-nixos-system-nixos-btw-27.05.20261228.c4761e9`. It is unrooted and may be collected.

- Tested OBS version and NVENC probe, both usagebar command entry points (CLI version and TUI help), Toofan startup with --version, and availability of adb, scrcpy and phonecam. Verified OpenScreen's generated launcher points at the shared FFmpeg, which reports LGPL, exposes libopenh264 and decoded a test AAC stream to PCM. No desktop switch, recording session, graphical login or provider authentication was tested.
- For a usagebar update, select a release, compare its Linux x86_64 archive digest with the [release metadata](https://api.github.com/repos/akitaonrails/ai-usagebar/releases/tags/v1.64.0), run `nix store prefetch-file --json URL` and update version and SRI hash together. Check both tools. If nixpkgs gains a current cached version, prefer it.
- When updating OpenScreen, check [the helper flags](https://github.com/getopenscreen/openscreen/blob/ac7432253fc5a1addd341ca4183c360135977e71/nix/ffmpeg-lgpl.nix) and [CLI override](https://github.com/getopenscreen/openscreen/blob/ac7432253fc5a1addd341ca4183c360135977e71/nix/package.nix). If upstream unifies them, remove the local override. Smoke-test waveform display, a short recording and H.264 export on the next activated generation.
- Zen and Bloodshot have no matching package in this pin and already use binaries. gh-notify is a single fetched script. The nixpkgs script is a different 2024 revision. The mpv override adds MPRIS to a wrapper. None justify losing functionality for compile savings.

## Remaining update costs

| Package | Observed phases | Recommended action |
|---|---|---|
| OpenScreen | One FFmpeg about 27m, compositor 6m49s, speech helper 6m44s, PipeWire helper 2m28s, app 3m59s | Largest optional source stack left. If OBS and gpu-screen-recorder cover your work, trial removing the module and input together. Keep it for editing, zoom or transcription. |
| OpenCode Desktop 2.6.7 | 21m50s build | First optional GUI to reconsider if T3 and the CLI cover it. Already from nixpkgs, but the exact CLI and desktop outputs missed the official cache at review time. Alt+O launches Desktop in Niri. Keep the CLI if removing the GUI. |
| ChatGPT primary runtime and desktop | 19m34s runtime, 2m30s app | Mostly unpacking and patching. The local override provides window class and icons. Stock ChatGPT also missed the cache. Keep if using desktop plugins and integrations. The web shortcut alone does not cover those. |
| NVIDIA kernel modules | 9m05s build plus 56s install | Hardware support tied to the kernel. Keep for PRIME, NVENC and suspend. Avoid kernel or driver changes solely for build time. |
| Antigravity IDE and Cursor | 8m12s and 8m03s | Mostly packaging binaries. Keep the IDEs used regularly. Niri already binds Zed on Mod+C. The separate agy CLI path in usagebar is distinct from the IDE. |
| Spicetify and Zen | 5m55s install and 3m01s fixup | Lower priority. Keep Zen if a non-Chromium fallback is useful. |

Nixpkgs membership does not guarantee a cache hit. Compare the exact output hash. Unfree licensing often prevents redistribution, as the [Nixpkgs manual](https://nixos.org/manual/nixpkgs/unstable/#sec-allow-unfree) explains. A locally repackaged vendor binary can spend minutes in fixup without compiling the application.

## Disk review

### Outside the system closure

| Check first | Measured footprint | What to do |
|---|---:|---|
| Steam compatibility tools | **13 GiB** inside 43 GiB total Steam data | Eight local GE-Proton builds, 11-9 through 11-17 except 11-13, about 1.6 GiB each. NixOS also provides GE-Proton 11-19 through `modules/nixos/gaming.nix`. Check Steam's default and per-game Compatibility selections first. Keep versions required by games and one tested fallback. Review the rest in the tool that installed them. |
| Steam games | 24 GiB under steamapps/common | Uninstall unused titles in Steam. Preserve compatdata (2.5 GiB, can include saves). Do not add these rows to the Steam total. |
| Docker | 4.644 GB of build cache and 2.895 GB of images marked reclaimable | Start with old build layers. One container was running. Avoid deleting volumes or assuming reported sizes are additive. Use [BuildKit's age and storage policies](https://docs.docker.com/build/cache/garbage-collection/) if this keeps growing. |
| npm | 7.7 GiB including 6.1 GiB _cacache and 1.6 GiB _npx | Inspect infrequently used npx tools first. [npm cache guidance](https://docs.npmjs.com/cli/v11/commands/npm-cache/) explains verification and refetching. |
| Go | 7.7 GiB build cache and 4.8 GiB module downloads | Retain for active work. [Go's tool reference](https://pkg.go.dev/cmd/go#hdr-Build_and_test_caching) explains reuse. Clearing both trades disk for downloads and recompilation. |
| Brave | 4.1 GiB under ~/.cache/BraveSoftware | Review cached files in browser settings, preserving cookies, profiles and sign-in data. |

### Optional system packages

These are rounded logical sizes from the running store graph. For apps I followed references from the system root again while excluding the app path and measured paths no longer reachable. This estimates the cost after accounting for shared dependencies. It cannot predict exact savings after rebuilding wrappers, retaining generations, hard links or filesystem compression.

| Candidate | Approximate MiB | Judgment |
|---|---:|---|
| ChatGPT desktop and primary runtime | 2,317 | Largest optional desktop app here. Keep if using its runtime or browser tools. The Niri Mod+A web shortcut opens a different experience. |
| Iosevka Term Nerd Font | 1,141 | Best low-disruption package candidate. Only its declaration in `modules/nixos/fonts.nix` was found. Foot, Kitty and Fuzzel select JetBrains Mono. Check external editor preferences first. Caskaydia, Hack and Fira Code together add about 178 MiB. |
| Zoom | 1,110 | Consider the browser if meeting features permit. |
| Cursor / Antigravity IDE / Zed | 1,005 / 569 / 420 | Choose one daily GUI and keep Neovim. Removing an unused editor saves more than removing many CLI utilities. |
| Rust offline docs | 721 | Retain rustc if used. Consider project-specific Rust or a narrower documentation policy only if offline docs are unnecessary. |
| MBROLA voices | 645 | Pulled through speech-dispatcher. Check accessibility and read-aloud needs before touching speech support. |
| Mindustry | 572 | Includes a 474 MiB JDK. Optional for occasional gaming. |
| Wine / Anki / Telegram | 519 / 520 / 456 | Keep by actual use. A package appearing in this table does not imply it runs at startup. |

### Rollbacks and cleanup

The 11 system generations (68–78) together referenced about 72.2 GiB of logical paths. Only **39.5 MiB** lay outside the newest three. Generation 77 holds a different nixpkgs snapshot and is a useful rollback. Pruning to three right now would have little impact. Recheck after subsequent upgrades. The Home Manager timer runs `nh clean user --keep 3` weekly, not system profile cleanup. The old `result` symlink was dangling and retained nothing. The store's .links directory represents hard-link deduplication. Never clean it manually. See [Nix garbage collection and rollbacks](https://nix.dev/manual/nix/2.35/package-management/garbage-collection).

## Responsiveness and developer workflow

- **Boot** took 29.58s on this boot, including 15.66s in initrd and 8.67s in userspace. Docker (0.99s) followed NetworkManager-wait-online (2.94s) on the critical chain. Those timings do not guarantee four seconds of savings. If no containers must start at boot, test `virtualisation.docker.enableOnBoot = false;` in `modules/nixos/virtualisation.nix` for socket activation. Check restart policies first. The current container's policy was “no”. Keep network wait and encryption intact. Libvirt was already idle and socket-listening.
- **EasyEffects** consumed about 4,718 CPU seconds over 7h13m, averaging about 18% of one logical core. Vesktop's scope recorded about 5,104 CPU seconds over 4h34m, about 31% of one core. These are session averages including active use. Compare five-minute idle intervals with the same audio and call state before disabling effects or changing clients.
- **Vicinae** looked large at about 1.2 GiB in its systemd scope, but the scope also contained Electron and OpenCode processes. The server alone showed about 123 MiB RSS at a later sample. Niri uses it for launcher, clipboard, emoji and power. Keep it unless profiling points to its own processes. T3's active agent slice also reached about 3 GiB including cache during this audit. Avoid summing parent and child scopes.
- **Niri** starts a polling shell at line 86 of `modules/home-manager/files/niri/config.kdl` that waits for Mutter ScreenCast then kills the GNOME portal. This looks like a startup ordering workaround. If investigating, test screen sharing and recording after a fresh login before removing it. The obar startup uses an absolute checkout path. Keep a fallback if moving that checkout. Noctalia startup is commented but shortcuts still call it. Do not blindly delete it.
- **Build load** currently allows 12 jobs and cores=0, meaning each cooperating build may request all 12 logical CPUs. Try `--max-jobs 2 --cores 4` on a real update while working and compare responsiveness. It may increase elapsed time for one large job. No global cap was set. See [Nix build parallelism](https://nix.dev/manual/nix/2.35/advanced-topics/cores-vs-jobs).
- **Keep everyday tools simple.** Keep the shell, Git, editor, search tools, Docker integration and frequently used Go tools available. For occasional SDKs, conflicting Node versions, Java, project-specific Rust and database clients, start with `nix shell` or a project devShell. Existing Home Manager enables [nix-direnv](https://github.com/nix-community/nix-direnv). Use `use flake` in a reviewed project's .envrc and approve it locally. See [automatic activation](https://nix.dev/guides/recipes/direnv). Moving a package between the system and Home Manager alone rarely changes storage. Cached development shells may keep paths alive.

## Repeatable checks for the next review

Run in Bash from /etc/nixos. The build writes to the store without activating. Read the dry run before starting a changed build.

```bash
target=.#nixosConfigurations.nixos-btw.config.system.build.toplevel
git status --short
nix flake check --no-build --no-write-lock-file
nix build "$target" --dry-run --no-link
new=$(nix build "$target" --no-link --print-out-paths)
nix store diff-closures /run/current-system "$new"
nix path-info -Sh /run/current-system "$new"
env -u LD_LIBRARY_PATH "$new/sw/bin/obs-nvenc-test"
nix path-info -r --json --json-format 1 "$new" |
  jq -r 'to_entries | sort_by(-.value.narSize)[:25][] | [.value.narSize, .key] | @tsv'
systemd-analyze critical-chain
systemctl --user show easyeffects.service -p CPUUsageNSec -p ActiveEnterTimestamp
docker system df
du -sh ~/.local/share/Steam/compatibilitytools.d/* ~/.cache/go-build ~/.npm
```

Use `nix why-depends /run/current-system /nix/store/…` with an actual path from the running closure to trace unexpected dependencies. For a local build, find its derivation with `nix-store -q --deriver PATH` and inspect `nix log DRV` for phase timings. The [path-info manual](https://nix.dev/manual/nix/2.35/command-ref/new-cli/nix3-path-info) distinguishes a path's own size from a closure. Review one optional removal at a time and compare outputs before switching. Preserve unrelated staged work and avoid publishing local machine details unasked.

### Recover local build timings after a reset

The following read-only Bash and Python check matches local bzip2 logs against the running system's derivation graph. It skips logs already collected or never recorded locally. Change the root to a specific generation to compare past builds. The log directory layout and the phase text are Nix-version dependent.

```bash
python3 - <<'PY'
from pathlib import Path
import bz2, re, subprocess

def query(flag, path):
    return subprocess.check_output(["nix-store", "-q", flag, path], text=True).strip()

root = query("--deriver", "/run/current-system")
graph = {Path(p).name for p in query("--requisites", root).splitlines()}
rows = []
for path in Path("/nix/var/log/nix/drvs").glob("*/*.drv.bz2"):
    drv = path.parent.name + path.stem
    if drv not in graph:
        continue
    try:
        with bz2.open(path, "rt", errors="replace") as log:
            phases = [line.strip() for line in log if "Phase completed in " in line]
    except (EOFError, OSError):
        continue
    units = {"hour": 3600, "minute": 60, "second": 1}
    seconds = sum(int(n) * units[u] for phase in phases
                  for n, u in re.findall(r"(\d+) (hour|minute|second)", phase))
    if seconds:
        rows.append((seconds, drv[33:-4], " / ".join(phases)))
for row in sorted(rows, reverse=True)[:25]:
    print(*row)
PY
```
