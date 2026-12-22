#!/bin/bash
# Integrate fbcast + fixed hotspot key into official R6 rootfs and rebuild UBIFS
set -euo pipefail
R=/home/hxk/project/T113/r6root
CD=/mnt/d/Coding/Agent/Linux/t113-custom
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
SYS=$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host/arm-buildroot-linux-gnueabi/sysroot

echo "=== 1. install fbcast ==="
install -m 0755 "$CD/r6cast/fbcast" "$R/usr/bin/fbcast"
install -m 0755 "$SYS/usr/lib/libjpeg.so.8.2.2" "$R/usr/lib/libjpeg.so.8.2.2"
ln -sfn libjpeg.so.8.2.2 "$R/usr/lib/libjpeg.so.8"
ls -la "$R/usr/bin/fbcast" "$R/usr/lib/libjpeg.so.8.2.2"

echo "=== 2. patch t113-hotspot fixed key ==="
sed -i 's|^        key=.*$|        key=t113drive|' "$R/usr/bin/t113-hotspot"
sed -i '/\[ "${#key}" -eq 24 \]/d' "$R/usr/bin/t113-hotspot"
grep -n 'key' "$R/usr/bin/t113-hotspot" | head -8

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

echo "=== 4. rebuild rootfs.ubifs ==="
OUT=/home/hxk/project/T113/r6root_new.ubifs
rm -f "$OUT"
fakeroot -- bash -c "
  chown -h -R 0:0 '$R'
  '$SDK/build/bin/mkfs.ubifs' -m 4096 -e 258048 -c 375 -F -x zlib -r '$R' -o '$OUT'
"
ls -la "$OUT"
S=$(stat -c%s "$OUT")
echo "size=$S limit=$((375*258048))"
[ "$S" -lt $((375*258048)) ] || { echo "TOO BIG"; exit 1; }
echo ROOTFS_OK
