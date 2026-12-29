#!/bin/bash
# Note: This code is purely AI-generated.
# Verify the root add-on state in a LineageOS tree (and optionally a built product dir).
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TREE="${1:?usage: verify.sh <lineage-tree> [product-dir]}"
PRODUCT="${2:-}"
CONF="${ROOT_CONF:-$HERE/config/root.conf}"
# shellcheck disable=SC1090
. "$CONF"
KERNEL="$TREE/kernel/realme/sm6150"
ADDOUT="$TREE/vendor/rmx1992/addons"
PATCH="$HERE/patches/kernel/0001-KernelSU-Next-v3.1.0-legacy-susfs-v2.patch"
fail=0
ok()  { printf '  OK   %s\n' "$*"; }
bad() { printf '  FAIL %s\n' "$*"; fail=1; }
PROVIDER="${ROOT_PROVIDER:-ksu_next}"

if [ "$PROVIDER" = "ksu_next" ]; then
  git -C "$KERNEL" apply --reverse --check "$PATCH" 2>/dev/null \
    && ok "kernel KSU/SUSFS patch applied" || bad "kernel KSU/SUSFS patch NOT applied"
  [ -f "$KERNEL/drivers/kernelsu/Kconfig" ] && ok "drivers/kernelsu present" || bad "drivers/kernelsu missing"
  [ -f "$ADDOUT/KernelSU/Android.mk" ] && [ -f "$ADDOUT/KernelSU/KernelSU.apk" ] \
    && ok "KernelSU manager module staged" || bad "KernelSU manager module missing"
  grep -q "PRODUCT_PACKAGES += KernelSU" "$ADDOUT/root.mk" 2>/dev/null \
    && ok "root.mk includes KernelSU" || bad "root.mk missing KernelSU"
  if [ -n "$PRODUCT" ]; then
    C="$PRODUCT/obj/KERNEL_OBJ/.config"
    grep -qx 'CONFIG_KSU=y' "$C" 2>/dev/null && ok "kernel .config CONFIG_KSU=y" || bad "kernel .config missing CONFIG_KSU=y"
    grep -qx 'CONFIG_KSU_SUSFS=y' "$C" 2>/dev/null && ok "kernel .config CONFIG_KSU_SUSFS=y" || bad "kernel .config missing CONFIG_KSU_SUSFS=y"
    n="$(grep -cE ' (ksu_|susfs_)' "$PRODUCT/obj/KERNEL_OBJ/System.map" 2>/dev/null || true)"
    [ "${n:-0}" -gt 0 ] && ok "System.map has $n ksu_/susfs_ symbols" || bad "System.map has no ksu_/susfs_ symbols"
    if [ -f "$PRODUCT/product/app/KernelSU/KernelSU.apk" ] || [ -f "$PRODUCT/system/product/app/KernelSU/KernelSU.apk" ]; then
      ok "product image has KernelSU.apk"
    else
      bad "product image missing KernelSU.apk"
    fi
    if [ -f "$PRODUCT/product/etc/rmx1992-addons/ksu_module_susfs_1.5.2+.zip" ] || [ -f "$PRODUCT/system/product/etc/rmx1992-addons/ksu_module_susfs_1.5.2+.zip" ]; then
      ok "product has SUSFS module zip"
    else
      bad "product missing SUSFS module zip"
    fi
  fi
elif [ "$PROVIDER" = "magisk" ]; then
  git -C "$KERNEL" apply --reverse --check "$PATCH" 2>/dev/null && bad "kernel KSU/SUSFS patch still applied" || ok "kernel clean of KSU/SUSFS patch"
  [ -f "$ADDOUT/Magisk/Android.mk" ] && ok "Magisk module staged" || bad "Magisk module missing"
else
  git -C "$KERNEL" apply --reverse --check "$PATCH" 2>/dev/null && bad "kernel KSU/SUSFS patch still applied" || ok "kernel clean of KSU/SUSFS patch"
fi
[ "$fail" -eq 0 ] && echo "root-addons verify: PASS" || echo "root-addons verify: FAIL"
exit "$fail"
