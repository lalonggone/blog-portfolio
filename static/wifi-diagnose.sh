#!/usr/bin/env bash
#
# wifi-diagnose.sh - figure out WHY your Wi-Fi keeps dropping, before you "fix" it.
#
# Companion to the post "My MacBook's Wi-Fi Kept Dropping on Linux."
# Read-only except for the two optional `iw reg` / sudo reads. Safe to run.
#
# Usage: ./wifi-diagnose.sh
#
set -u

say() { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }

# Find the wireless interface (first wl* device).
IF=""
for d in /sys/class/net/wl*; do [ -e "$d" ] && IF=$(basename "$d") && break; done
if [ -z "$IF" ]; then echo "No wireless interface (wl*) found. Is the driver loaded?"; exit 1; fi
echo "Wireless interface: $IF"

say "1. Signal strength (rule out weak RF)"
echo "   Strong is roughly -50 dBm; usable to about -67; anything past -70 is weak."
sudo iw dev "$IF" station dump 2>/dev/null \
  | grep -iE "signal|tx bitrate|tx failed|connected time" \
  || echo "   (not associated right now)"

say "2. Who is dropping the link? (the key question)"
echo "   locally_generated=1  -> YOUR machine quit (fixable: powersave / regdomain)."
echo "   locally_generated=0  -> the ROUTER kicked you (look at the AP / signal)."
if journalctl -b >/dev/null 2>&1; then
  journalctl -b --no-pager 2>/dev/null | grep "CTRL-EVENT-DISCONNECTED" | tail -5 \
    || echo "   No disconnect events logged this boot (good, or it just booted)."
  n=$(journalctl -b --no-pager 2>/dev/null | grep -c "locally_generated=1")
  echo "   Self-inflicted disconnects this boot: $n"
else
  echo "   (journalctl unavailable on this system)"
fi

say "3. Power saving (top cause of self-inflicted drops)"
for c in $(nmcli -t -f NAME connection show --active 2>/dev/null); do
  ps=$(nmcli -g 802-11-wireless.powersave connection show "$c" 2>/dev/null)
  [ -n "$ps" ] && echo "   $c -> powersave=$ps   (0/1 = default/on, 2 = off)"
done
echo "   Turn off:  sudo nmcli connection modify \"SSID\" 802-11-wireless.powersave 2"

say "4. Regulatory domain (an unset one caps TX power + channels)"
iw reg get 2>/dev/null | grep -i country | head -1 \
  || echo "   (iw not available)"
echo "   'country 00' means UNSET. Fix:  sudo iw reg set US   (use your country)"
echo "   Persist:  echo 'options cfg80211 ieee80211_regdom=US' | sudo tee /etc/modprobe.d/regdom.conf"

say "Note on scary-looking firmware errors"
echo "   'Direct firmware load for ...-pcie.txt failed with error -2' is NORMAL."
echo "   The driver probes model-specific variants and falls back to generic firmware."
echo "   Do not go down the NVRAM-extraction rabbit hole because of it."

echo
echo "Done. Read section 2 first: it tells you which of 3 and 4 you actually need."
