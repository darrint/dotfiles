#!/usr/bin/env bash
# netmon: one row per run of ping / DNS / HTTPS checks along the path
#   server -> OpenWrt (192.168.2.1) -> AT&T gateway (192.168.1.254) -> AT&T hop -> internet
# Output: $NETMON_DIR/YYYY-MM-DD.csv (local date), append-only.
set -u

DIR="${NETMON_DIR:-/var/lib/netmon}"
COUNT="${NETMON_PING_COUNT:-3}"
KEEP_DAYS="${NETMON_KEEP_DAYS:-30}"

# name=address, in path order (nearest first)
TARGETS=(
  "openwrt=192.168.2.1"
  "attgw=192.168.1.254"
  "atthop=107.207.164.1"
  "cf=1.1.1.1"
  "google=8.8.8.8"
)
HEADER="timestamp,openwrt_loss_pct,openwrt_rtt_ms,attgw_loss_pct,attgw_rtt_ms,atthop_loss_pct,atthop_rtt_ms,cf_loss_pct,cf_rtt_ms,google_loss_pct,google_rtt_ms,dns_system_ok,dns_system_ms,dns_1_1_1_1_ok,dns_1_1_1_1_ms,https_ok,https_ms"

mkdir -p "$DIR"
umask 022
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

now_ms() { date +%s%3N; }

# --- pings, all in parallel ---
for t in "${TARGETS[@]}"; do
  name="${t%%=*}"; addr="${t#*=}"
  ping -n -q -c "$COUNT" -i 0.3 -W 2 "$addr" >"$tmp/ping_$name" 2>&1 &
done

# --- DNS: unique name each run so caches can't hide an upstream failure ---
dns_check() { # $1 label, $2 optional server
  local server="${2:-}" q out rc start end status
  q="netmon-$(date +%s%N)-$RANDOM.example.com"
  start=$(now_ms)
  if [ -n "$server" ]; then
    out=$(dig +tries=1 +time=3 +nocookie "@$server" "$q" A 2>&1); rc=$?
  else
    out=$(dig +tries=1 +time=3 +nocookie "$q" A 2>&1); rc=$?
  fi
  end=$(now_ms)
  status=$(sed -n 's/.*status: \([A-Z]*\).*/\1/p' <<<"$out" | head -1)
  if [ "$rc" -eq 0 ] && { [ "$status" = "NOERROR" ] || [ "$status" = "NXDOMAIN" ]; }; then
    echo "1,$((end - start))"
  else
    echo "0,"
  fi
}
dns_check sys >"$tmp/dns_sys" &
dns_check cf 1.1.1.1 >"$tmp/dns_cf" &

# --- HTTPS ---
(
  code_time=$(curl -s -o /dev/null -w '%{http_code} %{time_total}' \
    --connect-timeout 3 --max-time 6 https://www.google.com/generate_204 2>/dev/null)
  code="${code_time%% *}"; t="${code_time##* }"
  if [ "$code" = "204" ]; then
    awk -v t="$t" 'BEGIN { printf "1,%.0f\n", t * 1000 }'
  else
    echo "0,"
  fi
) >"$tmp/https" &

wait

ts="$(date --iso-8601=seconds)"
row="$ts"
for t in "${TARGETS[@]}"; do
  name="${t%%=*}"
  f="$tmp/ping_$name"
  loss=$(sed -n 's/.*, \([0-9.]*\)% packet loss.*/\1/p' "$f" | head -1)
  rtt=$(sed -n 's|.*= [0-9.]*/\([0-9.]*\)/[0-9.]*/[0-9.]* ms.*|\1|p' "$f" | head -1)
  [ -z "$loss" ] && loss=100
  row="$row,$loss,$rtt"
done
row="$row,$(cat "$tmp/dns_sys"),$(cat "$tmp/dns_cf"),$(cat "$tmp/https")"

file="$DIR/$(date +%F).csv"
if [ ! -s "$file" ]; then
  echo "$HEADER" >>"$file"
fi
echo "$row" >>"$file"
chmod 644 "$file" 2>/dev/null || true

# --- rotation: drop daily files older than KEEP_DAYS ---
find "$DIR" -maxdepth 1 -type f -name '????-??-??.csv' -mtime +"$KEEP_DAYS" -delete
