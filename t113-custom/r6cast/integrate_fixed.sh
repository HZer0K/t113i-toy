#!/bin/bash
# Apply fbcast + hotspot patch onto the permission-correct extraction (r6root_fixed)
# and rebuild rootfs.ubifs.
set -euo pipefail
R=/home/hxk/project/T113/r6root_fixed
CD=/mnt/d/Coding/Agent/Linux/t113-custom
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
SYS=$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host/arm-buildroot-linux-gnueabihf/sysroot
[ -d "$SYS" ] || SYS=$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host/arm-buildroot-linux-gnueabi/sysroot

echo "=== 0. sanity: busybox/init executable? ==="
ls -la "$R/bin/busybox" "$R/sbin/init" "$R/etc/init.d/S99m238lvds"

echo "=== 1. install fbcast + libjpeg ==="
install -m 0755 "$CD/r6cast/fbcast" "$R/usr/bin/fbcast"
LIBJPEG=$(ls "$SYS"/usr/lib/libjpeg.so.8.* 2>/dev/null | head -1)
echo "libjpeg source: $LIBJPEG"
install -m 0755 "$LIBJPEG" "$R/usr/lib/libjpeg.so.8.2.2"
ln -sfn libjpeg.so.8.2.2 "$R/usr/lib/libjpeg.so.8"

echo "=== 2. patch t113-hotspot ==="
sed -i 's|^        key=.*$|        key=t113drive|' "$R/usr/bin/t113-hotspot"
sed -i '/\[ "${#key}" -eq 24 \]/d' "$R/usr/bin/t113-hotspot"
grep -n 'key=\|wpa_passphrase' "$R/usr/bin/t113-hotspot" | head -6
sh -n "$R/usr/bin/t113-hotspot" && echo "hotspot syntax OK"

echo "=== 3. add S45fbcast ==="
cat > "$R/etc/init.d/S45fbcast" <<'EOF'
#!/bin/sh
# Web screen mirror for PC / Android browser (http://192.168.53.1:8080)
run=/run/t113-fbcast
case "$1" in
    start)
        [ -x /usr/bin/fbcast ] || exit 0
        mkdir -p "$run" && chmod 0700 "$run" || exit 1
        if [ -f "$run/pid" ] && kill -0 "$(cat "$run/pid")" 2>/dev/null; then exit 0; fi
        /usr/bin/fbcast 8080 </dev/null >/tmp/fbcast.log 2>&1 &
        echo $! > "$run/pid"
        echo "fbcast started pid=$(cat "$run/pid")"
        ;;
    stop)
        [ -f "$run/pid" ] && kill "$(cat "$run/pid")" 2>/dev/null
        rm -f "$run/pid"
        ;;
    restart) "$0" stop; sleep 1; exec "$0" start ;;
    *) echo "Usage: $0 start|stop|restart"; exit 2 ;;
esac
exit 0
EOF
chmod 0755 "$R/etc/init.d/S45fbcast"
sh -n "$R/etc/init.d/S45fbcast" && echo "S45fbcast syntax OK"

echo "=== 4. rebuild rootfs.ubifs ==="
OUT=/home/hxk/project/T113/r6root_new.ubifs
rm -f "$OUT"
fakeroot -- bash -c "
  chown -h -R 0:0 '$R'
  '$SDK/build/bin/mkfs.ubifs' -m 4096 -e 258048 -c 375 -F -x zlib -r '$R' -o '$OUT'
"
ls -la "$OUT"
S=$(stat -c%s "$OUT")
echo "size=$S"

echo "=== 5. verify rebuilt ubifs perms ==="
V=/home/hxk/project/T113/r6verify_perm
rm -rf "$V"; mkdir -p "$V"
fakeroot -- python3 -m ubireader.scripts.ubireader_extract_files -o "$V" "$OUT" >/tmp/v.log 2>&1
ls -la "$V/bin/busybox" "$V/etc/init.d/S45fbcast" "$V/usr/bin/fbcast" "$V/usr/bin/t113-hotspot" "$V/usr/lib/libjpeg.so.8" 2>&1
if [ -x "$V/bin/busybox" ] && [ -x "$V/etc/init.d/S45fbcast" ] && [ -x "$V/usr/bin/fbcast" ]; then echo "PERMS_OK"; else echo "PERMS_BAD"; fi
grep -n "key=" "$V/usr/bin/t113-hotspot" | head -3
