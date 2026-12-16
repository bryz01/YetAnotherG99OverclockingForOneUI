#!/system/bin/sh
# KernelSU install-time script.
# Patches the bundled UNPATCHED oc_mt6789.ko exactly once, using CRC values
# harvested from the device it is being flashed on, and rewrites the module's
# vermagic to the running kernel.

DEVICE_PROFILE="$MODPATH/config/device_profile.prop"

# Defaults; overridable by config/device_profile.prop
EXPECTED_MODEL="SM-A075*"
# Optional space-separated extra model globs (same MT6789/One UI 9 base).
EXPECTED_MODELS=""
EXPECTED_ONEUI_MAJOR="8.5"
REQUIRE_ONEUI=1

[ -f "$DEVICE_PROFILE" ] && . "$DEVICE_PROFILE"

getprop_first() {
    for _p in "$@"; do
        _v="$(getprop "$_p" 2>/dev/null)"
        if [ -n "$_v" ]; then
            echo "$_v"
            return 0
        fi
    done
    return 1
}

check_target() {
    MODEL="$(getprop_first ro.product.model ro.vendor.product.model ro.product.system.model)"
    if [ -z "$MODEL" ]; then
        ui_print "- Device model property is empty"
        return 1
    fi
    _model_ok=0
    for _pat in $EXPECTED_MODELS $EXPECTED_MODEL; do
        case "$MODEL" in
            $_pat) _model_ok=1; break ;;
        esac
    done
    if [ "$_model_ok" != "1" ]; then
        ui_print "- Unsupported device: $MODEL"
        return 1
    fi

    if [ "$REQUIRE_ONEUI" = "1" ]; then
        ONEUI="$(getprop_first \
            ro.build.version.oneui.release \
            ro.build.version.oneui \
            ro.system.build.version.oneui.release \
            ro.system.build.version.oneui)"
        if [ -z "$ONEUI" ]; then
            ui_print "- One UI version property not found"
            return 1
        fi
        case "$ONEUI" in
            "$EXPECTED_ONEUI_MAJOR"*) ;;
            *) ui_print "- Unsupported One UI: $ONEUI (expected major $EXPECTED_ONEUI_MAJOR)"; return 1 ;;
        esac
    else
        ui_print "- One UI version check disabled by config"
    fi

    return 0
}

ui_print "- OC MT6789 (Samsung G99) install-time CRC + vermagic patch"

if ! check_target; then
    abort "Unsupported device or One UI version"
fi

if [ ! -f "$MODPATH/oc_mt6789.ko" ]; then
    abort "Missing unpatched oc_mt6789.ko"
fi

if [ ! -f "$MODPATH/bin/kopatch" ]; then
    abort "Missing bin/kopatch"
fi

chmod 0755 "$MODPATH/bin/kopatch"

if [ ! -x "$MODPATH/bin/kopatch" ]; then
    abort "bin/kopatch could not be made executable"
fi

# Ensure every script is executable regardless of how the zip was built.
for _f in apply_oc.sh restore_oc.sh gpu_auto_volt.sh service.sh verify.sh selftest.sh; do
    [ -f "$MODPATH/$_f" ] && chmod 0755 "$MODPATH/$_f"
done
chmod 0644 "$MODPATH/config/config.prop" "$MODPATH/config/device_profile.prop" \
    "$MODPATH/config/extra_crcs.map" "$MODPATH/module.prop" 2>/dev/null
[ -f "$MODPATH/webroot/index.html" ] && chmod 0644 "$MODPATH/webroot/index.html"

ui_print "- Model: $(getprop ro.product.model)"
ui_print "- One UI: $(getprop_first ro.build.version.oneui.release ro.build.version.oneui)"
ui_print "- Kernel: $(uname -r)"
ui_print "- Harvesting CRCs from device modules"

"$MODPATH/bin/kopatch" patch "$MODPATH/oc_mt6789.ko" \
    --module-dir /vendor/lib/modules \
    --module-dir /vendor_dlkm/lib/modules \
    --extra-crcs "$MODPATH/config/extra_crcs.map" \
    --vermagic "$(uname -r)" \
    --output "$MODPATH/oc_mt6789.ko.patched" \
    --strict || abort "CRC/vermagic patch failed; module was not installed"

mv -f "$MODPATH/oc_mt6789.ko.patched" "$MODPATH/oc_mt6789.ko"
chmod 0644 "$MODPATH/oc_mt6789.ko"

printf '%s\n' "$(uname -r)" > "$MODPATH/flashed_kernel"

ui_print " "
ui_print "- CRC patch complete"
ui_print "- Patched kernel: $(uname -r | cut -d'-' -f1)"
ui_print "- Re-patch on boot if kernel changes"
