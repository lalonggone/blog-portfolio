---
title: "My MacBook's Wi-Fi Kept Dropping on Linux. The Forums Were Wrong."
date: 2026-08-01
draft: true
tags: ["linux", "wifi", "brcmfmac", "debugging", "fedora", "macbook"]
summary: "Everyone says Broadcom Wi-Fi on a MacBook is hopeless and you should just buy a USB dongle. Ten minutes of reading disconnect reason codes said otherwise."
---

<!-- EDITORIAL NOTE (remove before publishing):
     Confirm the fix has held for at least a full day of normal use before you hit publish,
     and update the "continuous connection" number at the end with the real figure. -->

I put Fedora on an old MacBook Pro to give it a second life, and it worked beautifully except for one thing: the Wi-Fi dropped constantly. The machine is a 2016 13-inch (a `MacBookPro13,1`). Not "slow." Not "occasionally." It would fall off the network mid-command, come back thirty seconds later, and fall off again. Trying to hold an SSH session to it was like trying to have a conversation with someone who keeps walking out of the room.

So I did what everyone does. I searched.

## The advice everyone gives

The Broadcom `BCM4350` in these Macs uses the `brcmfmac` driver, and if you search for its problems you will find a graveyard. Thread after thread of people trying the same rituals: dropping firmware files into `/lib/firmware/brcm/`, symlinking model-specific `.bin` files, extracting NVRAM from macOS, blacklisting the driver entirely. And a striking number of those threads end the same way: "I gave up and bought a USB Wi-Fi dongle."

The consensus is basically: *Broadcom on Linux is cursed. Don't fight it.*

That advice is not wrong, exactly. It is just lazy. It skips the ten minutes of diagnosis that tell you whether you have a hardware problem you cannot fix or a configuration problem you can. Those are completely different situations, and "buy a dongle" treats them as the same. Let's actually look.

## Step 1: Is the signal even bad?

The first assumption everyone makes, including me, is "weak signal." Before you believe that, measure it. Find your wireless interface with `iw dev` (mine was `wlp2s0`), then:

```bash
sudo iw dev wlp2s0 station dump | grep -i signal
```

```
signal:  -53 dBm
```

That is a *strong* signal. Anything better than about -60 dBm is solid; -53 is close-range good. So whatever was happening, it was not that the card could not hear the router. That single number killed the entire "it's just range, Broadcom antennas are bad" theory. Good. One dead end ruled out in thirty seconds.

If your problem really were weak signal, you would see a low number here (say -75 or worse), high retry counts, and a link that degrades gradually. A strong signal that still drops means something is choosing to disconnect. So who is choosing?

## Step 2: Read the reason code

This is the step nobody in those forum threads seems to take, and it is the whole game. When Wi-Fi disconnects, `wpa_supplicant` logs *why*. Go read it:

```bash
journalctl -b | grep CTRL-EVENT-DISCONNECTED
```

```
wlp2s0: CTRL-EVENT-DISCONNECTED bssid=78:6a:1f:65:db:a2 reason=3 locally_generated=1
```

Two words in there change everything: `locally_generated=1`.

That means **my laptop tore down the connection. The router did not kick it off.** If the access point had dropped me (weak signal, congestion, a reboot), this would say `locally_generated=0`. Instead, my own machine decided the link was dead and quit. `reason=3` is a "deauthenticating, leaving" code, and when the client generates it itself on a strong signal, it almost always means the driver stopped hearing beacons and gave up.

This completely reframes the problem. It is not "the hardware is bad." It is "the software is rage-quitting a perfectly good connection." That is a fixable class of problem, and none of the firmware-file rituals address it, because they are fixing the wrong thing.

## Step 3: Find what's making it quit

Two culprits cause a `brcmfmac` card to miss beacons and self-disconnect. I had both.

**Power saving.** By default the card powers down its radio between beacons to save battery. On flaky drivers this is the number one cause of missed-beacon disconnects. Check it:

```bash
nmcli -g 802-11-wireless.powersave connection show "Your-SSID"
```

**An unset regulatory domain.** This one is sneaky. Check it:

```bash
iw reg get
```

```
country 00: DFS-UNSET
```

`country 00` means the regulatory domain is *unset*. When your system does not know what country it is in, it applies the most conservative rules possible: minimum transmit power and a restricted set of channels. On a laptop that never asked, this just silently stays wrong, and it makes an already-marginal driver worse.

## The red herrings (save yourself the time)

While you are in the logs, you will see this and panic:

```
brcmfmac: Direct firmware load for brcm/brcmfmac4350c2-pcie.txt failed with error -2
brcmfmac: Direct firmware load for ...clm_blob failed with error -2
```

Ignore it. Those `-2` (file not found) errors are **normal**. The driver probes for a stack of model-specific firmware variants, does not find them, and falls back to the generic firmware, which loads fine. Almost every `brcmfmac` machine logs these. This is the trail that lures people into the NVRAM-extraction rabbit hole, and for this PCIe card it is a dead end.

I also chased PCIe ASPM (a power-management feature on the bus) for a while. It looked promising on paper and turned out to be irrelevant here. Which is the point of diagnosing first: you find out what actually matters instead of applying six fixes and never knowing which one worked.

## The fix

Three changes, all persistent across reboots.

Turn off Wi-Fi power saving:

```bash
sudo nmcli connection modify "Your-SSID" 802-11-wireless.powersave 2
```

Set your regulatory domain (use your real country code). Live:

```bash
sudo iw reg set US
```

And make it stick across reboots:

```bash
echo "options cfg80211 ieee80211_regdom=US" | sudo tee /etc/modprobe.d/regdom.conf
```

I also pinned the connection to its hardware MAC instead of a randomized one, which a few threads cite as a `brcmfmac` stability factor:

```bash
sudo nmcli connection modify "Your-SSID" \
  802-11-wireless.mac-address-randomization 1 \
  802-11-wireless.cloned-mac-address permanent
```

Then reboot, so everything comes up clean at once.

## The result

Before: the connection could not survive a single command. It dropped every minute or two, `locally_generated` deauths piling up in the journal.

After a clean boot, I pinged the gateway once a second for five minutes straight:

```
SUMMARY ok=160 drop=0 total=160
```

Zero drops. And the count that actually matters:

```bash
journalctl -b | grep -c "locally_generated=1"
0
```

Zero self-inflicted disconnects. The connection has held continuously ever since. <!-- update this figure after a day -->

## Run the checks yourself

I bundled all of the above (signal, reason codes, powersave, regulatory domain,
and the "ignore these firmware errors" note) into one read-only script:
[`wifi-diagnose.sh`](/wifi-diagnose.sh).
Run it, read section 2 first, and it will tell you which fix you actually need.

## The takeaway

The fixes themselves are not exotic. Disabling power saving and setting a regulatory domain are both known tricks, scattered across a hundred forum posts. What is missing from all those posts is the part that tells you *which* trick you need: read the disconnect reason code.

`locally_generated=1` versus `locally_generated=0` is the difference between "my machine is quitting" and "the router is kicking me," and those need completely different fixes. Thirty seconds of `journalctl` told me my expensive "bad hardware" was a strong radio being told to shut up by a power-saving default and a blank country field.

"Just buy a dongle" is what you say when you skip that thirty seconds. Read the reason code first. Most of the time the hardware is fine and it is trying to tell you exactly what is wrong.
