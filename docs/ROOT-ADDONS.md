# rmx1992-root-addons — configuration and verification

> **Note:** All documentation and code in this project are purely AI-generated.

## Profiles

| Profile | ROOT_PROVIDER | Kernel patch | Manager APK | SUSFS module zip | Magisk APK |
|---|---|---|---|---|---|
| `testing.conf` (default now) | `ksu_next` | applied | `KernelSU` product app | staged in `/product/etc/rmx1992-addons/` | no |
| `magisk.conf` | `magisk` | not applied | no | no | `Magisk` product app (needs patched boot image) |
| `none.conf` | `none` | reverted/not applied | no | no | no |

Only one provider may be active at a time: KernelSU-Next and Magisk both own the `su` path and module
loader. The default testing profile selects KernelSU-Next.

## Upstream pins (`upstreams.lock`)

- KernelSU-Next v3.1.0 (`KernelSU_Next_v3.1.0_33024-release.apk`, `ksud-aarch64-linux-android`) —
  matches the kernel driver ABI imported as `KernelSU-Next v3.1.0 legacy-susfs-v2` (original import:
  RjTangpos/kernel_realme_sm6150 `d76228fad6c5`, 2026-05-03; upstream `KernelSU-Next/KernelSU-Next`).
- SUSFS kernel base: `gitlab.com/simonpunk/susfs4ksu` branch `kernel-4.14` @ `77905b5a071e6f3669e3b1814cea30147c0801da`;
  integrated backports are SUSFS v2.1.0 (`bc8714889d91` etc. in RjTangpos history).
- SUSFS userspace module: `sidex15/susfs4ksu-module` release `v1.5.2+_R28` (`ksu_module_susfs_1.5.2+.zip`).
- Magisk v31.1 (`topjohnwu/Magisk`, `Magisk-v31.1.apk`) — optional profile.

## Verification

- `scripts/verify.sh ~/lineageos` checks: patch applied (or provider state), staged files present,
  optional `--after-build out/target/product/X2` verifies `.config` has `CONFIG_KSU=y`/`CONFIG_KSU_SUSFS=y`
  and `System.map` contains `ksu_`/`susfs_` symbols, and the manager APK/ksud/module zip exist in product.
- CI: `.github/workflows/validate.yml` checks the patch applies to the clean kernel branch and that the
  lockfile assets verify; `.github/workflows/sync-upstreams.yml` checks upstream drift and opens an issue.
- Every change must be reflected in project `docs/ADDITIONS.md` (what is enabled/disabled and why).
