#!/bin/bash
# Note: This code is purely AI-generated.
# Apply the selected root provider into a LineageOS source tree (run on the build host after sync).
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TREE="${1:?usage: apply.sh <lineage-tree> [root.conf]}"
CONF="${2:-$HERE/config/root.conf}"
[ -f "$CONF" ] || { echo "addon-root: missing config $CONF" >&2; exit 12; }
# shellcheck disable=SC1090
. "$CONF"

KERNEL="$TREE/kernel/realme/sm6150"
ADDOUT="$TREE/vendor/rmx1992/addons"
PATCH="$HERE/patches/kernel/0001-KernelSU-Next-v3.1.0-legacy-susfs-v2.patch"
PREBUILTS="$HERE/prebuilts"
log() { printf 'addon-root: %s\n' "$*"; }
die() { printf 'addon-root: ERROR: %s\n' "$*" >&2; exit 12; }

[ -d "$KERNEL" ] || die "kernel tree not found at $KERNEL"
[ -f "$PATCH" ] || die "kernel patch missing: $PATCH"
mkdir -p "$ADDOUT"

patch_present() { git -C "$KERNEL" apply --reverse --check "$PATCH" 2>/dev/null; }

remove_patch() {
  if patch_present; then
    git -C "$KERNEL" apply --reverse "$PATCH"
    log "reverted kernel patch $(basename "$PATCH")"
  fi
}

write_app_mk() { # $1 module dir, $2 module name, $3 apk file
  mkdir -p "$1"
  cp "$3" "$1/$2.apk"
  cat > "$1/Android.mk" <<MK
LOCAL_PATH := \$(call my-dir)
include \$(CLEAR_VARS)
LOCAL_MODULE := $2
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_CLASS := APPS
LOCAL_MODULE_SUFFIX := \$(COMMON_ANDROID_PACKAGE_SUFFIX)
LOCAL_SRC_FILES := $2.apk
LOCAL_CERTIFICATE := PRESIGNED
LOCAL_PRODUCT_MODULE := true
include \$(BUILD_PREBUILT)
MK
}

clean_generated() {
  rm -rf "$ADDOUT/KernelSU" "$ADDOUT/Magisk" "$ADDOUT/files" "$ADDOUT/root.mk"
}

PROVIDER="${ROOT_PROVIDER:-ksu_next}"
case "$PROVIDER" in
  ksu_next)
    if patch_present; then
      log "kernel patch already applied"
    else
      if ! git -C "$KERNEL" apply --check "$PATCH" 2>/dev/null; then
        # A previous sync can leave untracked files from the patch behind while the tracked hooks were
        # reset by repo sync's clean step. Remove only the known KSU/SUSFS paths before re-applying.
        git -C "$KERNEL" clean -fdxq -- \
          drivers/kernelsu fs/susfs.c include/linux/susfs.h include/linux/susfs_def.h \
          arch/arm64/configs/ksu.config 2>/dev/null || true
      fi
      git -C "$KERNEL" apply --check "$PATCH" \
        || die "kernel patch cannot apply to $KERNEL (has the kernel tree diverged?)"
      git -C "$KERNEL" apply "$PATCH"
      log "applied kernel patch $(basename "$PATCH")"
    fi
    bash "$HERE/scripts/fetch-upstreams.sh" "$PREBUILTS" KernelSU_Next_v3.1.0_33024-release.apk ksud-aarch64-linux-android ksu_module_susfs_1.5.2+.zip || die "upstream asset fetch/verify failed"
    clean_generated
    mkdir -p "$ADDOUT/files"
    if [ "${INCLUDE_MANAGER_APK:-1}" = "1" ]; then
      write_app_mk "$ADDOUT/KernelSU" KernelSU "$PREBUILTS/KernelSU_Next_v3.1.0_33024-release.apk"
      printf 'PRODUCT_PACKAGES += KernelSU\n' > "$ADDOUT/root.mk"
      log "staged KernelSU-Next manager APK as product app module KernelSU"
    else
      : > "$ADDOUT/root.mk"
    fi
    if [ "${INCLUDE_SUSFS_MODULE:-1}" = "1" ]; then
      cp "$PREBUILTS/ksu_module_susfs_1.5.2+.zip" "$ADDOUT/files/ksu_module_susfs_1.5.2+.zip"
      printf 'PRODUCT_COPY_FILES += vendor/rmx1992/addons/files/ksu_module_susfs_1.5.2+.zip:$(TARGET_COPY_OUT_PRODUCT)/etc/rmx1992-addons/ksu_module_susfs_1.5.2+.zip\n' >> "$ADDOUT/root.mk"
      cp "$PREBUILTS/ksud-aarch64-linux-android" "$ADDOUT/files/ksud-aarch64-linux-android"
      printf 'PRODUCT_COPY_FILES += vendor/rmx1992/addons/files/ksud-aarch64-linux-android:$(TARGET_COPY_OUT_PRODUCT)/etc/rmx1992-addons/ksud-aarch64-linux-android\n' >> "$ADDOUT/root.mk"
      log "staged ksud + SUSFS userspace module zip (INCLUDE_SUSFS_MODULE=1)"
    fi
    ;;
  magisk)
    remove_patch
    bash "$HERE/scripts/fetch-upstreams.sh" "$PREBUILTS" Magisk-v31.1.apk || die "upstream asset fetch/verify failed"
    clean_generated
    write_app_mk "$ADDOUT/Magisk" Magisk "$PREBUILTS/Magisk-v31.1.apk"
    printf 'PRODUCT_PACKAGES += Magisk\n' > "$ADDOUT/root.mk"
    log "staged Magisk APK as product app module Magisk (KernelSU/SUSFS NOT applied)"
    log "NOTE: Magisk still needs a patched boot image; this profile only installs the app"
    ;;
  none)
    remove_patch
    clean_generated
    log "no root provider selected; generated add-on files removed"
    ;;
  *) die "unknown ROOT_PROVIDER '$PROVIDER' (use ksu_next|magisk|none)" ;;
esac
exit 0
