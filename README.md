# rmx1992-root-addons

> **Note:** All documentation and code in this project are purely AI-generated.

Separate, opt-in root stack for the RMX1992 LineageOS 24.0 build:

- **KernelSU-Next v3.1.0 (legacy-susfs-v2) + SUSFS v2.1.0 kernel integration** — extracted from the
  previous folded kernel tree into `patches/kernel/0001-KernelSU-Next-v3.1.0-legacy-susfs-v2.patch`
  (upstream: `KernelSU-Next/KernelSU-Next`, `gitlab.com/simonpunk/susfs4ksu`).
- **KernelSU-Next manager APK**, **ksud** (aarch64) and **sidex15/susfs4ksu-module** zip — fetched from
  pinned upstream releases and verified against `upstreams.lock`.
- **Magisk v31.1** — optional alternative profile (not active by default; conflicts with KernelSU-Next).

Default profile for now: `testing.conf` = KernelSU-Next + SUSFS + manager APK + ksud + SUSFS module zip
staged in the build tree (`/product/etc/rmx1992-addons/`); the manager APK is installed as a product app.

Configuration: `config/root.conf` (copy of `config/profiles/testing.conf`). Switch profiles by editing
`config/root.conf` and pushing; the next build-host sync applies it.

Integration: the server `sync.sh` clones/pulls this repo to `~/addons/root-addons`, then runs
`scripts/apply.sh ~/lineageos`. The script:

1. applies the kernel patch to `kernel/realme/sm6150` (idempotent, `git apply --reverse --check` aware),
2. fetches and SHA256-verifies the pinned upstream assets into `prebuilts/`,
3. stages `vendor/rmx1992/addons/` in the source tree: `KernelSU/Android.mk` + `KernelSU.apk`,
   `files/ksud-aarch64-linux-android`, `files/ksu_module_susfs_1.5.2+.zip`, and generated `root.mk`.

The device tree conditionally inherits `vendor/rmx1992/addons/root.mk` via `inherit-product-if-exists`.

See `docs/ROOT-ADDONS.md` for upstreams, verification, and profile details.
