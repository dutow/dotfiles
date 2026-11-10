# dcont: persistent caches and tool installs

Brief for the agent working on `~/.dotfiles` (`dcont`, `dcont-entrypoint`, the ansible roles).
Findings come from a symnesis dev session inside a `dotfiles-tumbleweed` container, 2026-11-10.

## Problems seen

1. **Conan package cache is lost on every container restart.**
   `~/.conan2` lives in the container home, the container runs with `--rm`, nothing mounts or symlinks it.
   Every restart costs a full rebuild of boost and friends (20+ minutes) before the project builds again.

2. **User-site python tools break after an image rebuild.**
   The entrypoint exports `PYTHONUSERBASE=$AICONT_PERSIST/python`.
   The persisted tree is versioned by interpreter (`persist/python/lib/python3.14/site-packages`), the image was rebuilt with mise python 3.15, so `persist/python/bin/conan` fails with `ModuleNotFoundError: No module named 'conans'`.
   The image also bakes its own conan into `~/.local/lib/python3.15`, but the same env var hides that user site, so `~/.local/bin/conan` fails the same way.
   Result: two conan launchers on PATH, both dead, until someone runs `pip install --user conan` again.

3. **Python tools do not trust the mitmproxy CA.**
   conan (requests) fails with `CERTIFICATE_VERIFY_FAILED` against center2.conan.io.
   Workaround used per session: `cat /etc/ssl/ca-bundle.pem /usr/local/share/dcont-mitmproxy-ca.crt > bundle.pem`, then `REQUESTS_CA_BUNDLE=bundle.pem SSL_CERT_FILE=bundle.pem`.
   Node already gets `NODE_EXTRA_CA_CERTS` from the entrypoint, python gets nothing.

4. **Other per-session losses** (same root cause as 1, smaller cost):
   - `~/.cache` (ccache, pip, uv, playwright browsers, clangd index)
   - `~/.npm` (npm download cache, 184 MB)
   - `~/.cargo/registry` and `~/.cargo/git`
   - `~/.local/share/fonts` (chromium/playwright crashes without fonts, the image has none)

5. **Minor:** `/usr/bin/psql` and `pg_isready` wrappers print `/etc/sysconfig/postgresql: No such file or directory` on every call. Harmless, noisy. An empty file in the image fixes it.

## Suggested changes

### A. Persistent cache dir, separate from the context

Caches are big, safe to delete, and useful across contexts. They should not live under `~/.aicont/<context>/persist` next to credentials.

- New host dir, default `~/.cache/dcont/<tag>` (override `DCONT_CACHE_DIR`), mounted at `/home/$USER/.dcont-cache`. Keyed by image tag, since compiled artifacts depend on the distro toolchain. Not keyed by context.
- Entrypoint exports, creating the dirs as needed:
  - `CONAN_HOME=~/.dcont-cache/conan2`
  - `CCACHE_DIR=~/.dcont-cache/ccache`
  - `npm_config_cache=~/.dcont-cache/npm`
  - `PIP_CACHE_DIR=~/.dcont-cache/pip`
  - `UV_CACHE_DIR=~/.dcont-cache/uv`
  - `PLAYWRIGHT_BROWSERS_PATH=~/.dcont-cache/ms-playwright`
  - `CARGO_HOME` stays, but symlink `~/.cargo/registry` and `~/.cargo/git` into `~/.dcont-cache/cargo/`
- `dcont cache ls|clear [--tag T]` for housekeeping.
- Caveat for conan: the cache holds binaries built against the image's compiler and libstdc++. Conan's package id covers compiler version, so a distro upgrade produces new packages next to the stale ones, it does not break. Stale ones just take space, hence `dcont cache clear`.

### B. Python tools: stop using the user site for CLIs

- Install python CLIs (conan, lit, ...) in the image with `uv tool install` or pipx. Each tool gets its own venv, bound to the interpreter it was installed with, so an interpreter bump at image build time rebuilds them together.
- Drop `PYTHONUSERBASE` from the entrypoint, or keep it but make the path interpreter-versioned and stop hiding the image's own user site. Runtime installs by agents should go to `UV_TOOL_DIR=$AICONT_PERSIST/uv-tools` with `UV_TOOL_BIN_DIR=$AICONT_PERSIST/bin`; uv recreates a tool venv when its interpreter is gone (`uv tool upgrade --reinstall`), a one-liner the entrypoint can run when the image python version differs from a stamp file in persist.
- Remove the stale `persist/python/bin` from PATH once nothing installs there.

### C. CA trust for python and friends

- At image build, write a combined bundle (system CAs + mitmproxy CA) to `/usr/local/share/dcont-ca-bundle.pem`. Better: add the mitmproxy CA to the system trust store (`update-ca-certificates`), then the system bundle is the combined one.
- Entrypoint exports, when the CA file exists: `REQUESTS_CA_BUNDLE`, `SSL_CERT_FILE`, `CURL_CA_BUNDLE`, `GIT_SSL_CAINFO`, `CARGO_HTTP_CAINFO` pointing at that bundle. `NODE_EXTRA_CA_CERTS` is already there.

### D. Small items

- Fonts: install a basic font package in the image (`google-noto-sans-fonts` or `dejavu-fonts`) so headless chromium starts.
- `touch /etc/sysconfig/postgresql` in the image (tumbleweed postgres client wrappers).
- Docker socket: project sessions cannot build or run images from inside dcont (no docker/podman CLI in the container). Fine as a policy, but then image builds must run in forgejo actions or on the host; say so in LOCALDEV.md so sessions do not try.

## Acceptance check

In a fresh container, twice in a row (restart between):

```
conan --version                       # works, no pip install
cd /storage/webd/symnesis/symnesis
conan install . -pr:a conan/clang.profile -s build_type=Debug --build=missing
```

First run downloads/builds, no CA error, no env vars set by hand. Second run after restart finishes in seconds with everything `Cache`.
`psql --version` prints one line. `git ls-remote ssh://git@git.home.arpa/symnesis/symnesis.git` works with no extra flags.
