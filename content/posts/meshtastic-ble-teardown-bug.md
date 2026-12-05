---
title: "The BLE Teardown Bug in meshtastic-python"
date: 2026-08-29
draft: false
tags: ["python", "bluetooth", "meshtastic", "open-source", "debugging"]
summary: "BLEInterface.close() could hang forever on Linux with Python 3.14 and bleak 2.1.1. Tracing it turned up two bugs and a third hiding in the review of the fix."
---

Building the automated poller for [my mesh logger and XMPP bridge](/posts/meshtastic-xmpp-bridge/) turned up a real bug in `meshtastic-python`, the library both the Meshtastic CLI and my poller use to talk to a node over Bluetooth. `BLEInterface.close()` could hang forever. It was not a rare edge case. On Linux with Python 3.14 and `bleak` 2.1.1, talking to a RAK4631, it happened on nearly every teardown.

There were two problems stacked together. The disconnect step waited on bleak's own disconnect call with no timeout, so when bleak stalled, and on my setup it reliably did, the wait never returned. Even if it had, the next step tried to join the event-loop thread with no timeout either, so the process could still wedge there on its own. A second, unrelated bug sat in the same code. If a read got interrupted by a mid-read disconnect, the variable holding the incoming bytes was never assigned, so the code that checked the result crashed with an `UnboundLocalError` instead of ending the loop cleanly.

The fix for the hang bounds both waits with a five-second timeout and treats hitting that timeout as good enough, since teardown is best-effort anyway and the connection is going away regardless. The second fix was smaller: initialize the read buffer before the read happens, so a mid-read disconnect unwinds through the normal path instead of crashing on an undefined variable. I tested against real hardware rather than just the test suite, running ten rapid connect, fetch, disconnect cycles against the actual RAK4631 on two firmware versions. Before the fix it hung on all ten. After, zero hangs and zero unclean exits.

I opened a [pull request](https://github.com/meshtastic/python/pull/967) upstream. An automated review flagged that my fix abandoned the disconnect task on timeout instead of cancelling it, so I pushed a follow-up to cancel it cleanly. Answering that review is where I noticed a third bug. If the device disconnects on its own, out of range or powered off, rather than me calling `close()` deliberately, bleak fires its disconnect callback on its own event-loop thread, and that callback also calls `close()`, which then tries to join the thread it is already running on. Python raises `RuntimeError: cannot join current thread` right away. It is a different failure from the hang, fast and loud instead of slow and silent, but it still leaves the client in a bad state. It was separate enough that I filed it as [its own issue](https://github.com/meshtastic/python/issues/968) rather than expanding the first PR.

The PR is tested against real hardware but still not merged. The self-join bug has its own branch and a draft writeup I have not filed yet.
