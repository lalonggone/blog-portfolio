---
title: "WordPress Security & Incident Response"
date: 2026-10-31
---

Most "cleaned" hacked sites aren't. A scanner flags the visible damage, a service
deletes it, the ticket closes, and the site gets marked clean while the way the
attacker got in stays open. The part you can see is the part they don't mind you
finding. The reinfection shows up weeks later and looks like a brand new hack.

Closing the door for real means reading the code left behind and the server logs,
not matching known-bad signatures. That's the work I do. I also host sites, so the
server underneath isn't a second vendor to chase when something breaks.

## What a real cleanup looks for

Deleting the obvious payload is the easy part. The persistence is what gets a site
reinfected, and it's what an automated scan skips:

- Rogue admin accounts and silently elevated users
- Backdoors tucked into a must-use plugin, a theme function, or an innocuous-looking core file
- Cron jobs and scheduled tasks that re-drop the payload after it's removed
- Modified `wp-config.php`, `.htaccess`, and auto-prepend hooks that reinfect on every request
- Database-resident injections that a file scanner never reads
- The entry point itself, traced back through the access logs, whether that was a stolen admin password, an unpatched plugin, a weak host, or a reused credential from somewhere else

When the entry point is a password or a server misconfiguration rather than a
plugin, a file scan finds nothing and the site stays open. Reading the logs is how
you tell the difference.

## How this differs from Sucuri and the rest

The big security subscriptions run $229 to $549 a year, bill the firewall
separately, answer tickets on a 6-to-30-hour clock, and clean only as deep as the
scanner reaches. None of them host your site, so when the fix lives in server config
or the access logs, you end up relaying messages between two vendors who each point
at the other.

You work with me directly. I read the logs, hunt for the persistence an automated
scan skips, and when I host the site too I can see the whole picture instead of
guessing at it from outside.

## Who you're talking to

GoDaddy and WP Engine sell convenience, and it's real until you have a problem. Then
it's a ticket queue: you write in and get whoever's free, usually someone who's
never seen your site and is reading off a script, and half the time the answer is a
prompt to upgrade your plan.

I'm one person. You email me and you get me, and I already know your site because I
set it up or moved it over myself. Active hacks move to the front of the line.
Everything else gets a same-or-next-day response from someone who knows the site
before you finish describing it.

## How I work

**Hacked site, right now.** I remove the malware, hunt down every backdoor and rogue
admin account, trace how they got in, close it, and hand you a plain-language report
of what happened and what let them in. Every compromise is different, so I scope the
cost once I've seen the site. Tell me it's active and I'll look fast.

**Ongoing protection and hosting.** For sites that aren't on fire: updates, off-site
backups, monitoring, hardening, and cleanup if something slips through. Host with me
too and the site lives on a server I patch and watch, with one person to call when it
breaks instead of a hosting company and a security vendor pointing at each other. See
the [care plans](/services/) for how that's structured.

## Getting started

Email me at [laura@longgone.dev](mailto:laura@longgone.dev) with your site URL and
what's going on. If it's an active hack, say so in the subject line and I'll move it
to the front.
