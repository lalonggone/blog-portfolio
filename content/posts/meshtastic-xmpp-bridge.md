---
title: "Custom Mesh Logger and XMPP Bridge"
date: 2026-08-10
draft: false
tags: ["meshtastic", "xmpp", "self-hosting", "python", "bluetooth", "automation"]
summary: "A single Bluetooth connection slot turned into a two-week detour through an unshippable library bug, and ended with mesh messages routed through my own XMPP server instead of a push notification service I don't control."
---

Since my phone isn't constantly connected to my home node, I ran into a problem. While I'm out, the home node stores all the messages in its own internal log but wouldn't show up in the app when I reconnected. I didn't even know this was a problem for a while, I just assumed all the messages would appear as soon as I connected my phone back to the node. Turns out, the only way I can see those messages is if I plug the node into my computer over USB and read the log directly with CLI tools -- thank god for CLI tools. If a message came in while the phone was connected to the node, the app showed it fine. It just never caught up on anything from while I was gone. There's no official documentation on this that I could find, just a [community thread asking the same question](https://meshtastic.discourse.group/t/will-meshtastic-buffer-messages-if-bluetooth-connection-is-off/4674) and a [related open bug](https://github.com/meshtastic/Meshtastic-Android/issues/3467) about the app going stale on a connection that still looks active.

I didn't necessarily want a phone notification for every message as much as one place for all the messages to live, although I thought of building an XMPP bridge for that anyway. But first I built the logger. These are the first things I've built on top of the platform. The custom logger is cool because it doesn't care whether a message happened to arrive during that brief connection window or was already sitting in the node's log waiting. It picks up everything either way.

A Meshtastic node only takes one Bluetooth connection at a time, so whatever's doing the polling for me has to be the only thing connected. I put a raspberry Pi near the window, a few feet from where the home node lives and had it check in every two hours via BLE. I think that's plenty for how chatty my local mesh is, and I already had a logger script that could run once, grab everything, and exit (this part is important, explained in the next section). The only thing missing was wiring all this up to something that would ping me when it found something.

## The close() call that never returns

Wiring that up surfaced its own bug: on Python 3.14 with `bleak` 2.1.1, closing the Bluetooth connection can hang forever with no error, which will quietly wedge a script that's supposed to run unattended every two hours. I traced it, fixed it, and opened a PR upstream, though it's currently closed for reasons that have nothing to do with whether the fix works. The workaround running in my own script today is simpler: a hard timeout on teardown, an explicit disconnect at the OS level, and skipping the library's own broken cleanup on exit. [The full story, including a second bug that turned up while fixing the first one, gets its own post.](/posts/meshtastic-ble-teardown-bug/)

## Making it tell me something

The logging side was already solved before any of this started; the missing piece was somewhere to send a notification. I already run Prosody, a self-hosted XMPP server, on the same VPS as everything else, originally for a bot that pings me about server alerts and has been working great. The mesh got its own separate bot account there instead of reusing that one, since server alerts and mesh chatter felt like different enough categories of "ping me" that I didn't want them landing in the same thread.

The bridge itself is a line count check: before polling, count lines in the message log, poll, count again, and if the number went up, format the new lines and hand them to `go-sendxmpp`. Other nodes on the mesh aren't always close enough over LoRa to reach mine, so most polls don't find anything new, and the bot just stays quiet instead of pinging me over an empty poll.

```bash
BEFORE=$(wc -l < "$JSONL")
.venv/bin/python scripts/logger.py --once --window 45 >> data/poll.log 2>&1
AFTER=$(wc -l < "$JSONL")
NEW=$((AFTER - BEFORE))

if [ "$NEW" -gt 0 ]; then
  tail -n "$NEW" "$JSONL" | while IFS= read -r line; do
    FROM=$(echo "$line" | jq -r '.fromName // .fromId // "unknown"')
    TEXT=$(echo "$line" | jq -r '.decoded.text // ""')
    echo "Mesh message from $FROM: $TEXT" | $NOTIFY_CMD
  done
fi
```

The Pi and the VPS are already on the same private Tailscale network, so the bot traffic between them never touches the public internet. My phone client is the exception: it connects to Prosody the normal way any XMPP client does, over the public internet with TLS, since my phone isn't always sitting on the tailnet the way the Pi and VPS are, and I want a real notification wherever I am. The script pinging itself doesn't need that; it never leaves the house.

The notification side of this doesn't work without internet, which is the real tradeoff against a phone connected to the node directly. The Pi's side of it doesn't care; that's local Bluetooth to the node either way, so messages keep landing in the log with no connectivity at all. The notification is what doesn't reach me: the Pi needs to reach the VPS over Tailscale, and my phone needs a public path to Prosody, and if either leg is down, the message just waits in the log until it isn't.

The node checks in every two hours now. If it heard something on the mesh, I get a message through my own server, which I think is pretty cool. The other downside is that it's not instantaneous. I guess that's okay for now, the app still never catches up on what it missed while I was gone, and this way, at least something does.
