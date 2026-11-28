# Dotfiles

Configuration management for quickly setting up new Linux installations using **Ansible** for package management and **Dotbot** for symlinking configuration files.

Everything is specific to how I want to set things up, but the generic structure can be useful for others.

## Supported platforms

| OS                         | Console | WSL | Desktop |
|----------------------------|---------|-----|---------|
| Ubuntu LTS (22.04-26.04)   | yes     | yes | —       |
| openSUSE Tumbleweed        | yes     | yes | yes     |
| Oracle Linux (8, 9, 10)    | yes     | yes | —       |

Desktop environments currently only target Tumbleweed (Hyprland).

## Quick start

```bash
git clone --recursive <repo-url> ~/.dotfiles
cd ~/.dotfiles
./install.sh                          # auto-detect from hostname / environment
./install.sh --env wsl                # WSL setup (includes all dev sets)
./install.sh --env desktop            # full desktop (includes all dev sets)
./install.sh --sets cpp-dev,node-dev  # console + specific dev sets
```

The install script auto-detects the distribution, installs Ansible if needed, initializes submodules, and runs the playbook.

When no `--env` or `--sets` flags are given, the configuration is resolved in this order:

1. **Host-specific defaults** — if the machine's hostname matches a file in `inventory/host_vars/` (e.g. `ddesk.yml`, `dwork.yml`), those settings are used automatically.
2. **Auto-detection** — the `detect` role checks for WSL (via `/proc/version`) and sets the environment to `wsl` if detected, otherwise falls back to `console`.
3. For `desktop` and `wsl` environments, all package sets are included by default. For `console`, no optional sets are included unless specified.

## Architecture

```
install.sh          Entry point — parses args, bootstraps Ansible
site.yml            Main Ansible playbook (localhost)
ansible.cfg         Ansible configuration
inventory/
  localhost.yml     Local connection setup
  group_vars/       Global variables (home dir, distro key mapping)
  host_vars/        Per-host overrides (ddesk, dwork)
roles/              Ansible roles (one per component)
links/              Dotbot symlink configurations
```

### Environments

- **console** — minimal setup for servers, VMs, containers
- **wsl** — console + desktop apps that work under WSL
- **desktop** — full desktop environment with Hyprland

### Optional package sets

These are included automatically for `wsl` and `desktop` environments, but can be selected individually for console setups:

| Set          | What it installs                                        |
|--------------|---------------------------------------------------------|
| `cpp-dev`    | gcc, clang, cmake, ninja, meson, flex, bison, and libs  |
| `rust-dev`   | Rust toolchain (rustc, cargo, clippy, rustfmt) + rust-analyzer & cargo tools via mise |
| `ruby-dev`   | Ruby via mise, build dependencies                        |
| `node-dev`   | Node.js (LTS) via mise                                   |
| `python-dev` | Python & uv via mise, python3-dev headers                |
| `lean-dev`   | Lean 4 via elan (stable toolchain, lake)                 |
| `selenium`   | Firefox for headless browser automation                       |
| `android-dev`| JDK 21, Android SDK/NDK bootstrap helper, kotlin-language-server |
| `ai-tools`   | Claude Code, OpenAI Codex, Antigravity CLI (`agy`), opencode (requires node-dev for Codex) |
| `kubernetes` | Docker, minikube, kubectl, helm, k3d                      |
| `development-tools` | cosmian-kms (KMIP server + `ckms` CLI) for integration testing |

## Ansible roles

Roles are applied in order from `site.yml`. The `detect` role always runs first.

| Role            | Tags           | Condition                        | Purpose                                          |
|-----------------|----------------|----------------------------------|--------------------------------------------------|
| `detect`        | always         | —                                | Auto-detect distro, environment, and sets         |
| `base`          | base           | —                                | Core packages (curl, git, wget, ssh, jq)          |
| `shell`         | shell          | —                                | bash + ble.sh + starship prompt                   |
| `neovim`        | neovim         | —                                | Neovim + tree-sitter CLI (PPA on Ubuntu, upstream tarball on Oracle) |
| `git-tools`     | git-tools      | —                                | git, tig, delta, gh                               |
| `console-tools` | console-tools  | —                                | mc, ripgrep, fd, tmux, glances, go-task, wezterm mux server (nightly) |
| `cpp-dev`       | cpp-dev        | `'cpp-dev' in dotfiles_sets`     | C/C++ toolchain                                   |
| `rust-dev`      | rust-dev       | `'rust-dev' in dotfiles_sets`    | Rust toolchain + rust-analyzer + cargo tools via mise |
| `mise`          | mise           | any language dev set active       | mise universal version manager                    |
| `ruby-dev`      | ruby-dev       | `'ruby-dev' in dotfiles_sets`    | Ruby via mise + build dependencies                |
| `node-dev`      | node-dev       | `'node-dev' in dotfiles_sets`    | Node.js (LTS) via mise                            |
| `python-dev`    | python-dev     | `'python-dev' in dotfiles_sets`  | Python & uv via mise + dev headers                |
| `lean-dev`      | lean-dev       | `'lean-dev' in dotfiles_sets`    | Lean 4 via elan (`~/.elan`)                          |
| `selenium`       | selenium       | `'selenium' in dotfiles_sets`    | Firefox for headless browser automation              |
| `android-dev`   | android-dev    | `'android-dev' in dotfiles_sets` | JDK + Android SDK/NDK bootstrap (lives in aicontext persist) |
| `ai-tools`      | ai-tools       | `'ai-tools' in dotfiles_sets`    | AI development tools (Claude Code, Codex, Antigravity, opencode) |
| `kubernetes`    | kubernetes     | `'kubernetes' in dotfiles_sets`  | Docker, minikube, kubectl, helm, k3d                 |
| `development-tools` | development-tools | `'development-tools' in dotfiles_sets` | Generic dev binaries — cosmian-kms server + `ckms` CLI |
| `desktop`       | desktop        | env is `desktop` or `wsl`        | Ghostty, WezTerm, Mesa, Wayland libs, NVIDIA/AMD drivers (opt.) |
| `hyprland`      | hyprland       | env is `desktop`                 | Hyprland WM + uwsm, greetd, waybar, wofi, etc.    |
| `desktop-apps`  | desktop-apps   | env is `desktop`                 | Desktop apps (zypper + Flatpak)                    |
| `vagrant`       | vagrant        | env is `desktop`                 | Vagrant + libvirt/KVM provider, virt-manager       |
| `wsl`           | wsl            | env is `wsl`                     | WSL-specific config (placeholder)                  |
| `links`         | links          | —                                | Dotbot symlinks (always last)                      |

### Desktop apps (Tumbleweed)

Native packages (zypper): Firefox, Thunderbird, KeePassXC, VS Code, podman, scrcpy, android-tools, qemu-kvm

Flatpak (via Flathub): Slack, Discord, Dropbox, Android Studio

The desktop role also adds the local user to the `kvm` group so the Android
emulator (and other KVM workloads) can use `/dev/kvm`. Re-login required
after first install.

### Vagrant + KVM (Tumbleweed)

Vagrant is not in the Tumbleweed repos, so the role installs the latest upstream
RPM from HashiCorp (it bundles its own ruby, no distro dependencies) and then
builds the `vagrant-libvirt` plugin against the system libvirt. Re-running the
role upgrades Vagrant when a new release is out.

KVM side: modular libvirt daemons (`virtqemud` & friends, socket activated),
`virt-manager`, and the `default` NAT network started + set to autostart. The
local user is added to the `libvirt` and `kvm` groups - re-login required after
first install.

`VAGRANT_DEFAULT_PROVIDER=libvirt` is exported from `.bashrc`, so `vagrant up`
picks libvirt without a `--provider` flag.

### GPU drivers

GPU vendor is selected per host via the `desktop_gpu` variable in `inventory/host_vars/`. Valid values: `nvidia`, `amd`, `none` (default).

```yaml
# inventory/host_vars/<hostname>.yml
desktop_gpu: nvidia   # G06 driver packages + NVIDIA Container Toolkit + CDI spec
desktop_gpu: amd      # RADV Vulkan + Mesa VA-API + ROCm (rocminfo, rocm-smi, rocm-opencl, rocm-hip)
desktop_gpu: none     # rely on in-kernel drivers + base Mesa only
```

The `amd` profile assumes the in-kernel `amdgpu` driver. For very new hardware (RDNA4 / gfx12) make sure `kernel-firmware-amdgpu` is current and the installed ROCm version supports the GPU.

## Dotbot symlinks

The `links` role runs Dotbot with two config files:

**`links/base.conf.yaml`** (always):

| Link                | Target             |
|---------------------|--------------------|
| `~/.gitconfig`      | `gitconfig`        |
| `~/.config/nvim`    | `nvim/`            |
| `~/.bashrc`         | `bash/.bashrc`     |
| `~/.bash_profile`   | `bash/.bash_profile` |
| `~/.mc`             | `mc/`              |

**`links/desktop.conf.yaml`** (desktop/wsl only):

| Link                | Target             |
|---------------------|--------------------|
| `~/.config/ghostty` | `ghostty/`         |
| `~/.config/wezterm` | `wezterm/`         |
| `~/.Xresources`     | `Xresources`       |
| `~/.fonts`          | `fonts/`           |

## Managed configurations

- **bash** — [ble.sh](https://github.com/akinomyoga/ble.sh) (syntax highlighting, autosuggestions, shared history), bash-completion, `.env` autoload on `cd` (asks first, remembers yes/no per dir), starship prompt, mise activation. ble.sh only loads on a real terminal, so agents get plain bash
- **mise** — universal version manager for Ruby, Node.js, Python, Rust (replaces rvm, system nodejs/npm, pip, rustup)
- **Neovim** — Packer plugins, Treesitter, LSP (clangd), Telescope, nvim-tree, gitsigns, Solarized theme
- **Git** — delta pager, zdiff3 merge style
- **Ghostty** — Fira Code Nerd Font, Solarized Dark theme
- **WezTerm** - same font/colors as Ghostty (palette copied into `wezterm.lua`). Nightly builds everywhere
  (copr on Tumbleweed/Oracle, fury apt on Ubuntu) so the mux protocol matches between client and
  `wezterm-mux-server`, which every install gets. `wezterm connect SSHMUX:<host>` uses `~/.ssh/config` hosts.
- **Hyprland** — shared base config + per-host overrides, greetd with gtkgreet (launched via Hyprland compositor)
- **Midnight Commander** — Solarized theme
- **Fonts** — Fira Code Nerd Font (multiple weights)

## Container images

The `dcont` command builds container images provisioned with dotfiles — useful for AI agent environments or reproducible dev setups. It supports docker (preferred) and podman. It is symlinked to `~/.local/bin/dcont` so it's available from anywhere.

### Supported distros

`ubuntu-26.04`, `ubuntu-24.04` (default), `ubuntu-22.04`, `tumbleweed`, `oracle-9`, `oracle-8`

### Setup

Container builds require a sudo password for the in-container user. Generate `.container_sudo_password` (gitignored) containing a SHA-512 hash:

```bash
openssl passwd -6 'your-password' > .container_sudo_password
```

You'll be prompted for the plaintext password at build time (verified against the hash).

### Usage

```bash
# Build with defaults (ubuntu-24.04, all sets)
dcont build

# Build a specific distro with specific sets
dcont build --distro tumbleweed --sets cpp-dev,ai-tools

# Run (ephemeral container with bash)
dcont run --mount /path/to/project

# Run with a named AI config context (persistent OAuth sessions)
dcont run --context my-project --mount /home/user/work:/work

# List / clean images
dcont list
dcont clean
```

Mounts landing on the container home (`--mount $HOME`, `/`, `/home`) are refused:
the entrypoint wipes `~/.ssh` and other dotfiles there, so the host copies would
go with them. Use an explicit target (`--mount $HOME:/work`) if you really need it.

Nested sandboxes (the openai codex sandbox) need a writable `/proc`, which
docker masks by default. Pass `--systempaths-unconfined` to drop the masked and
read-only path defaults. Docker only; podman handles these paths differently.

#### Containers inside dcont

`--nested` runs rootless podman inside the container, with `docker` /
`docker compose` wired to it (`podman-docker` shim, `DOCKER_HOST` pointing at a
podman API socket, so testcontainers and similar work too). Docker host only.
It adds `--systempaths-unconfined` and `/dev/net/tun`; the agent stays an
unprivileged uid on the host, nothing like mounting the host docker socket.

- The image store lives in the tag cache (`<cache>/containers`), so pulls and
  builds survive restarts. Only one session can own it; a second concurrent
  `--nested` session gets a throwaway store, dropped on exit.
- Inner container files land on the host owned by uids 524288+; `dcont cache
  clear` removes them through a root container.
- No cgroup limits (`--memory` etc.) for inner containers.
- With `--audit=strict|soft` inner traffic is filtered/proxied like the rest,
  but inner images don't trust the mitmproxy CA, so HTTPS inside them (e.g.
  `RUN zypper in ...` in a build) fails. Use `--audit=off` for that.

Bash tab completion is provided for all subcommands and their flags.

#### Project pinning via env vars

`dcont run` reads its defaults from environment variables, so per-project settings can live in a `.env` file that the shell autoloads when you `cd` into the project:

| Variable        | Equivalent flag | Notes                                                                 |
| --------------- | --------------- | --------------------------------------------------------------------- |
| `DCONT_TAG`     | `--tag`         |                                                                       |
| `DCONT_CONTEXT` | `--context`     |                                                                       |
| `DCONT_SHELL`   | `--shell`       |                                                                       |
| `DCONT_RUNTIME` | `--runtime`     |                                                                       |
| `DCONT_GPU`     | `--gpu`         | Truthy: `1`, `true`, `yes`, `on`                                      |
| `DCONT_SYSTEMPATHS_UNCONFINED` | `--systempaths-unconfined` | Truthy: `1`, `true`, `yes`, `on`           |
| `DCONT_NESTED`  | `--nested`      | Truthy: `1`, `true`, `yes`, `on`                                      |
| `DCONT_AUDIT`   | `--audit`       | `strict`, `soft` or `off` (default)                                   |
| `DCONT_MOUNT`   | `--mount`       | Single string, or newline-separated for multiple. Additive with CLI.  |
| `DCONT_NETWORK` | `--network`     | Same format and semantics as `DCONT_MOUNT`.                           |

CLI flags override scalar env vars; for `--mount` / `--network`, command-line values are appended to whatever the env vars provide.

For multiple mounts/networks, join them with newlines:

```bash
export DCONT_MOUNT=$(printf '%s\n' "$PWD" /data:/data)
export DCONT_CONTEXT=my-project DCONT_NETWORK=myproject_default
```

A single mount is just `export DCONT_MOUNT=$PWD`.

Networks listed in `~/.config/dcont/networks` (one per line, `#` comments) are joined by every `dcont run` on that machine, on top of `DCONT_NETWORK` and `--network`. Duplicates are dropped.

AI tool configs (Claude, Codex, Antigravity, opencode) are persisted per-context under `$DOTFILES_AICONT_DIR` (defaults to `~/.aicont`). Each context directory is mounted in full at `~/.aicontext` inside the container; `~/.claude`, `~/.codex` and `~/.gemini` are symlinks into that mount, and opencode's XDG paths (`~/.config/opencode`, `~/.local/share/opencode`, `~/.local/state/opencode`) point at `~/.aicontext/opencode/{config,share,state}`, so other LLM-related shared state (e.g. plugin repos) can live alongside them.

#### Per-context init script

For tools that don't fit the file-only model (shell installers, global npm
packages, etc.), each context can ship an `init.sh` that runs once at
container start, before the shell. Layout:

```
~/.aicont/<ctx>/
├── claude/        Claude config (mounted at ~/.claude)
├── codex/         Codex config (mounted at ~/.codex)
├── gemini/        Antigravity CLI config (mounted at ~/.gemini)
├── opencode/      opencode {config,share,state} (mounted at ~/.config/opencode, ~/.local/{share,state}/opencode)
├── init.sh        Optional, executable — your install recipe
└── persist/       Tool-managed install state (auto-created)
    └── gh/         GitHub CLI auth/config (mounted at ~/.config/gh)
```

The entrypoint exports these before running `init.sh`, so installers land in
`persist/` instead of clobbering the image's `~/.local` and `~/.config`:

| Variable             | Value                                    |
| -------------------- | ---------------------------------------- |
| `AICONT_PERSIST`     | `~/.aicontext/persist`                   |
| `PATH`               | prepended with `$AICONT_PERSIST/{bin,npm/bin}` |
| `NPM_CONFIG_PREFIX`  | `$AICONT_PERSIST/npm`                    |
| `UV_TOOL_DIR`        | `$AICONT_PERSIST/uv-tools`               |
| `UV_TOOL_BIN_DIR`    | `$AICONT_PERSIST/bin`                    |

Install python CLIs with `uv tool install`, not `pip install --user`: a user
site is tied to one interpreter and breaks when the image's python changes.
The entrypoint reinstalls uv tools whose interpreter disappeared.

Output is teed to `~/.aicontext/init.log`. A failing `init.sh` doesn't abort
container start — the error is logged and you drop into the shell. Wipe and
reinstall with `rm -rf ~/.aicont/<ctx>/persist` (the recipe in `init.sh`
remains).

Example `~/.aicont/explore/init.sh`:

```bash
#!/usr/bin/env bash
set -e
command -v cavemem >/dev/null || { npm install -g cavemem && cavemem install; }
command -v caveman >/dev/null || \
    curl -fsSL https://raw.githubusercontent.com/JuliusBrussee/caveman/main/install.sh | bash
```

#### Tool caches

Download/build caches live outside the context, per image tag, in
`$DCONT_CACHE_DIR/<tag>` (default `~/.cache/dcont/<tag>`), mounted at
`~/.dcont-cache`. The entrypoint points `CONAN_HOME`, `CCACHE_DIR`,
`npm_config_cache`, `PIP_CACHE_DIR`, `UV_CACHE_DIR`,
`PLAYWRIGHT_BROWSERS_PATH`, `~/.cargo/{registry,git}` and `~/.cache/opencode` there. Everything in
it is safe to delete: `dcont cache ls` / `dcont cache clear [--tag T]`.

#### Android SDK/NDK in containers

Images built with the `android-dev` set ship a JDK plus the
`dotfiles-android-init` helper. The helper downloads `commandlinetools` and
runs `sdkmanager` to install platform-tools, `platforms;android-35`,
`build-tools;35.0.0`, and `ndk;27.2.12479018`.

`ANDROID_HOME` is fixed at `~/Android/Sdk` everywhere — on a desktop host and
inside every container — so a project built in a container opens unchanged in
host Android Studio (its `sdk.dir` and NDK paths resolve to the same absolute
path either way). On the host the SDK is a real directory there; inside a
container `~/Android/Sdk` is a symlink into `~/.aicontext/persist/android/sdk`,
so the SDK is still per-context and survives rebuilds. Mutable state that
*doesn't* leak into project files — the gradle cache (`GRADLE_USER_HOME`) and
adb keys / AVDs (`ANDROID_USER_HOME`) — stays in the per-context persist dir
inside containers.

On a desktop host the `android-dev` role bootstraps `~/Android/Sdk`
automatically. Inside a container, bootstrap once per context by running
`dotfiles-android-init` manually after first `dcont run`, or by adding it to
that context's `init.sh`:

```bash
#!/usr/bin/env bash
set -e
command -v sdkmanager >/dev/null && [ -d "$ANDROID_HOME/platform-tools" ] \
    || dotfiles-android-init
```

Re-running is a fast no-op once the SDK is populated. The `ANDROID_HOME`,
`ANDROID_SDK_ROOT`, `ANDROID_USER_HOME`, `GRADLE_USER_HOME`, and `JAVA_HOME`
env vars are set automatically inside containers by the shell init.

Under `--audit=strict|soft`, the role imports the staged mitmproxy CA into
the JDK's truststore at image-build time so `sdkmanager` can validate
HTTPS through the proxy.

A `Taskfile.yml` is also provided for [go-task](https://taskfile.dev/) users:

```bash
task container:build                                       # default distro, all sets
task container:build DISTRO=tumbleweed SETS=cpp-dev,ai-tools
task container:build:all                                   # build all distros
task container:run MOUNT=/path/to/project CONTEXT=my-proj
task container:list
task container:clean
```

## Container egress audit

Off by default. With `--audit=strict`, agent HTTPS traffic is routed through
a per-invocation `mitmproxy` on the host, and an in-container `nft` firewall
blocks everything except the proxy port, joined container networks and ssh.

Logs are written to `~/.aicont-logs/<context>/<run-timestamp>/`:
- `flows.mitm` — full request/response (binary, replay with `mitmweb -r`)
- `summary.jsonl` — one line per request
- `secrets.jsonl` — flagged credential leaks (preview-masked)
- `blocked.jsonl` — domains blocked by the malicious-URL list

Modes (`--audit=` flag or `DCONT_AUDIT=` env var):
- `strict` — proxy + firewall
- `soft` — proxy only, no firewall (tools that ignore HTTPS_PROXY bypass)
- `off` (default) — no audit, no firewall

Compose-network peer traffic (any port, any protocol) bypasses the proxy
when joined via `--network`.

Python, curl and other tools with their own CA bundle get `SSL_CERT_FILE`,
`REQUESTS_CA_BUNDLE` and `CURL_CA_BUNDLE` pointing at the system bundle (which
includes the mitmproxy CA); node gets `NODE_EXTRA_CA_CERTS`.

JVM tools (`sdkmanager`, `gradle`, `mvn`, `kotlinc`, …) ignore
`HTTPS_PROXY`, so the entrypoint also exports `JAVA_TOOL_OPTIONS` with
the matching `-Dhttps.proxyHost`/`Port` flags whenever `HTTPS_PROXY` is
set — every JVM launched in the container picks this up automatically.

The optional malicious-URL blocklist is loaded from
`~/.config/dcont/blocklist.txt` if present (hosts file format).

### CA cert

`mitmproxy`'s CA is baked into the image at build time. If you rotate the CA
(`rm -rf ~/.mitmproxy && mitmdump --version`), rebuild images with `dcont build`.

## Git submodules

- `dotbot/` — [Dotbot](https://github.com/anishathalye/dotbot) symlink manager

## Running specific roles

Use Ansible tags to run only specific parts:

```bash
ansible-playbook site.yml --tags shell
ansible-playbook site.yml --tags "neovim,links"
```
