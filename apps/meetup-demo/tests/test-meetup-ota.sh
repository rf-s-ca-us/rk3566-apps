#!/bin/sh
# Host unit tests for meetup-ota thin wrapper over otactl and meetup-display.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
CLI="$ROOT/meetup-ota"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

log="$tmp/calls.log"
: > "$log"

cat > "$tmp/meetup-display" <<EOF
#!/bin/sh
echo "display \$*" >> "$log"
printf '{"slot":"A","ota_state":"idle"}\n'
EOF
chmod +x "$tmp/meetup-display"

cat > "$tmp/otactl" <<EOF
#!/bin/sh
echo "otactl \$*" >> "$log"
if [ "\${MOCK_OTACTL_RC:-0}" -ne 0 ]; then
	printf '{"ok":false,"error":"ota engine busy"}\n' >&2
	exit "\$MOCK_OTACTL_RC"
fi
printf '{"ok":true,"job_id":"job-1"}\n'
EOF
chmod +x "$tmp/otactl"

fail=0
assert_eq() {
	name=$1
	got=$2
	want=$3
	if [ "$got" = "$want" ]; then
		printf '  ok   %s\n' "$name"
	else
		printf '  FAIL %s: got [%s], want [%s]\n' "$name" "$got" "$want"
		fail=1
	fi
}

echo "== meetup-ota syntax"
sh -n "$CLI" && printf '  ok   sh -n meetup-ota\n' || fail=1

echo "== meetup-ota status"
: > "$log"
out=$(MEETUP_DISPLAY_BIN="$tmp/meetup-display" OTACTL_BIN="$tmp/otactl" "$CLI" status)
assert_eq "status call" "$(cat "$log")" "display --print-status"
assert_eq "status output" "$out" '{"slot":"A","ota_state":"idle"}'

echo "== meetup-ota start (default bundle)"
: > "$log"
out=$(MEETUP_DISPLAY_BIN="$tmp/meetup-display" OTACTL_BIN="$tmp/otactl" "$CLI" start)
assert_eq "start default call" "$(cat "$log")" "otactl install /var/lib/containers/ota/rk3566-v1.1.raucb --source meetup"
assert_eq "start default output" "$out" '{"ok":true,"job_id":"job-1"}'

echo "== meetup-ota start (explicit bundle)"
: > "$log"
MEETUP_DISPLAY_BIN="$tmp/meetup-display" OTACTL_BIN="$tmp/otactl" "$CLI" start https://example.test/update.raucb >/dev/null
assert_eq "start explicit call" "$(cat "$log")" "otactl install https://example.test/update.raucb --source meetup"

echo "== meetup-ota start (busy/409 propagated)"
if MEETUP_DISPLAY_BIN="$tmp/meetup-display" OTACTL_BIN="$tmp/otactl" MOCK_OTACTL_RC=1 "$CLI" start >/dev/null 2>&1; then
	printf '  FAIL start should propagate non-zero exit when otactl reports busy\n'
	fail=1
else
	printf '  ok   start propagates otactl failure exit code\n'
fi

echo "== meetup-ota reset-demo"
: > "$log"
MEETUP_DISPLAY_BIN="$tmp/meetup-display" OTACTL_BIN="$tmp/otactl" "$CLI" reset-demo >/dev/null
assert_eq "reset-demo call" "$(cat "$log")" "otactl switch-slot A --force --source meetup"

echo "== meetup-ota invalid usage"
if "$CLI" bogus >/dev/null 2>&1; then
	printf '  FAIL bogus subcommand should fail\n'
	fail=1
else
	printf '  ok   bogus subcommand exits non-zero\n'
fi

exit "$fail"
