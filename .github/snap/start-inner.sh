#!/bin/bash
# Runs inside the core24 container of start-test.sh: imports, unrar, SickGear answers HTTP 200 on 8081, and the start
# log has no Traceback or ERROR.
set -u
export SNAP=/snap/sickgear/current SNAP_COMMON=/tmp/common LC_CTYPE=C.UTF-8
export LD_LIBRARY_PATH="$SNAP/lib:$SNAP/usr/lib:$SNAP/usr/lib/$TRIPLET"
export PATH="$SNAP/usr/sbin:$SNAP/usr/bin:$SNAP/sbin:$SNAP/bin:$PATH"
mkdir -p "$SNAP_COMMON/data" && cd "$SNAP_COMMON" || exit 1
fail=0
"$SNAP/bin/python3" -c "import sys, lxml, cryptography, regex; print('python', sys.version.split()[0], 'imports ok')" \
  || fail=1
"$SNAP/bin/unrar" | head -2 | tail -1 || fail=1
start=$(date +%s)
"$SNAP/bin/python3" "$SNAP/sickgear/sickgear.py" --nolaunch --datadir "$SNAP_COMMON/data" >/tmp/sg.log 2>&1 &
pid=$!
code=none
for i in $(seq 1 120); do
  code=$("$SNAP/bin/python3" -c \
    "import urllib.request as u; print(u.urlopen('http://127.0.0.1:8081/', timeout=20).status)" 2>/dev/null) \
    && [ "$code" = 200 ] && break
  kill -0 $pid 2>/dev/null || { echo "SickGear stopped"; break; }
  sleep 10
done
echo "HTTP $code after $(( $(date +%s) - start )) s"
[ "$code" = 200 ] || fail=1
kill $pid 2>/dev/null; wait $pid 2>/dev/null
if grep -E 'Traceback|ERROR' /tmp/sg.log; then fail=1; fi
tail -5 /tmp/sg.log
if [ $fail = 0 ]; then echo "PASS start test"; else echo "FAIL start test"; tail -40 /tmp/sg.log; exit 1; fi
