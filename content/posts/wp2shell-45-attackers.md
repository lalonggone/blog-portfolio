---
title: "45 Strangers, One WordPress Bug, and a Very Long Night"
date: 2026-08-04
draft: true
tags: ["security", "wordpress", "self-hosting", "incident-response", "logs"]
summary: "A critical pre-auth RCE dropped in WordPress core. I went spelunking through my own server logs to find out if I got got, and fell into the best rabbit hole of my year."
---

<!-- EDITORIAL NOTE (remove before publishing):
     This draft was built from a real investigation of my own servers.
     Before publishing:
       - I stripped out my server IP, exact file paths, firewall rules, and the honeypot port
         on purpose (don't hand attackers a map). Decide how much infra detail you actually
         want public before you flip draft:false.
       - Double-check the dates and the researcher/CVE names against the linked sources.
       - Consider whether to name specific client/site domains or keep them generic.
     Sources are at the bottom. -->

So there's this thing called **wp2shell**, and if you run WordPress, it should have ruined your week in July.

It's a critical *pre-authentication remote code execution* bug in WordPress **core** itself. Not a plugin. Not your janky theme. Core. "Pre-auth" means an attacker needs no login, no password, nothing. "Remote code execution" means they get to run their code on your server. Put those two words together and you have roughly the worst phrase in web security. It's actually two bugs chained together (`CVE-2026-63030` and `CVE-2026-60137`): a logic flaw in WordPress's REST API batch endpoint, chained into a SQL injection. Alone, each is a shrug. Chained, an anonymous stranger goes from "GET /" to "I own your box."

It hit WordPress 7.0.0 and 7.0.1, and it was fixed in 7.0.2.

I run a few WordPress sites. So naturally my first reaction was: **am I cooked?**

## The good kind of paranoia

Here's the thing about running your own infrastructure: when something like this drops, there's no vendor to email and no "someone else is handling it." *You* are the someone else. So I did the thing you're supposed to do, which is stop guessing and go look.

The first instinct people have is "well, my site still loads, so I'm fine." That instinct is wrong and I want to hammer on it, because it nearly fooled me. **A hacked WordPress site returns a perfectly cheerful `200 OK`.** It'll serve spam to Google and malware to visitors while your uptime monitor sits there green and happy. HTTP status codes tell you the page loaded. They tell you nothing about whether the page is *yours*.

So instead of trusting the green checkmark, I checked the things that actually matter:

- **`wp core verify-checksums`**, which compares every core file on my server against the official ones from WordPress.org, byte for byte. If an attacker had modified core (the classic persistence trick is a plugin that quietly edits core files so it survives updates), this screams about it. Mine came back clean.
- **The admin user list.** The number one backdoor is a rogue admin account you didn't create. Mine had exactly the accounts I expected.
- **The uploads folder**, for stray `.php` files (an image folder should never contain code; a `.php` in there is almost always a webshell). Nothing.

Verdict: not compromised. The exploit had been *fired at me*, but nothing landed. I'll take it.

But that's not the interesting part. The interesting part was in the logs.

## They spray everything

I pulled every request to that vulnerable batch endpoint out of my access logs and started counting. **45 distinct source IP addresses** had thrown the wp2shell payload at my server. Forty-five. From all over the place, different countries, different networks, different hosting providers.

And here's the part that genuinely rewired my brain: **they don't check first.** I always assumed attackers were at least a little targeted, that they'd fingerprint your site, see "ah, WordPress," and then attack. Nope. It is *cheaper* to blindly fire the exploit at every address on the internet than to bother checking what's running there. A failed request costs them basically nothing.

How do I know? One of my domains that got absolutely hammered with wp2shell attempts was my **Nextcloud** instance. Which is not WordPress. At all. It has no WordPress, no batch endpoint, nothing for that exploit to touch. It ate a couple hundred of these probes and every single one accomplished exactly nothing. The scanners just machine-gun `/wp-json/batch/v1` at every hostname they can find and keep whatever tips over. My static site, my Nextcloud, a WordPress install, all sprayed identically.

If you take one thing from this post: **being pinged is not the same as being vulnerable.** Your logs will show attacks against software you don't even run.

## "The user-agent said wp2shell, so it was one guy, right?"

This tripped me up for a while. A bunch of the requests had a user-agent that literally said `wp2shell-mass`. Same string over and over, so my brain went "okay, one person, one tool."

Wrong, and understanding *why* it's wrong is the whole game. **A user-agent is a costume, not an ID.** It's just a text label the client sticks in the request, and whoever wrote the tool hardcoded that string. Everyone who runs the tool sends the same label. It's a brand stamped on a crowbar, and it tells you nothing about how many burglars own that model of crowbar.

Proof was right there in my own data: those 45 IPs used something like *two dozen different* user-agent strings. Only a handful actually admitted to being `wp2shell`. The overwhelming majority were dressed up as ordinary Chrome, Firefox, Safari, even an iPhone, to blend into normal traffic. Mixed in were a couple of legit research scanners too (shoutout LeakIX), which are definitely different people than the criminal ones. It wasn't one guy with one tool. It was a *crowd* with many tools, most of them wearing disguises.

## The scariest number: 90 minutes

Okay, the disclosure story, because it's wild.

wp2shell was found by a researcher (Adam Kues at Assetnote), and he did the honorable thing: reported it privately, so WordPress could build and ship the patch *before* the world found out. That's how it's supposed to work. Patch first, publicity second.

Except WordPress is **open source.** The patched version and the unpatched version both sit in public archives, and anyone can download both and *diff them*, line up the code side by side and see exactly which lines changed. The changed lines are a giant flashing arrow pointing at the bug. This is called patch diffing, and it means "we withheld the exploit details" buys you almost nothing.

How little? The first real-world exploitation attempts hit sensors roughly **90 minutes after the patch came out.** Ninety. Minutes. Attackers (also using AI to speed up the reverse-engineering, because of course) turned the fix back into a weapon and had it spraying the internet before most admins had finished their coffee.

Which reframes my whole "phew, I wasn't compromised" moment. My public site had auto-updated itself to the patched version a few hours before the attacks reached it. I originally told myself I had a few days of breathing room. I did not. The real window between "patch exists" and "the internet is on fire" was about an hour and a half. I didn't dodge this by days. I dodged it by *hours*, and mostly by luck.

## What I actually learned

- **"Auto-updates are on" is not the same as "auto-updates are happening."** My busy public site patched itself in time. My quiet sites silently did not, because the mechanism that triggers WordPress updates only fires when the site gets traffic, and no traffic means no updates. The sites that most need hands-off patching are exactly the ones that quietly rot. I fixed mine with a real system cron so it doesn't depend on visitors anymore.
- **Obscurity is not security.** I had a staging site I'd never linked anywhere, and the scanners found it anyway. The moment you get an HTTPS certificate, your hostname is published to public **certificate transparency logs** forever. Go search your own domain on crt.sh sometime, it's humbling. What actually protected that staging site wasn't secrecy, it was the password gate in front of it. The lock, not the hiding spot.
- **Green does not mean healthy.** Uptime monitoring would never have caught a compromise here. Content integrity is a separate problem that needs separate tools.
- **You will get attacked, constantly, forever, and it's not personal.** It's the background radiation of being reachable. The job isn't to not get shot at. It's to not be standing there with the door unlocked when the scan arrives.

I came out of this whole thing more fascinated than freaked out, which I think means I'm exactly where I want to be. Running your own stuff means you *are* the security team, and honestly? That turned out to be the fun part.

---

*Sources: [Rapid7's technical breakdown](https://www.rapid7.com/blog/post/etr-cve-2026-63030-wp2shell-a-critical-remote-code-execution-vulnerability-in-wordpress-core/), [Cyber Kendra's exploitation timeline](https://www.cyberkendra.com/2026/07/wp2shell-guide.html), [BleepingComputer](https://www.bleepingcomputer.com/news/security/wordpress-core-wp2shell-rce-flaws-get-public-exploits-patch-now/), and the [Eye Security defenders' guide](https://research.eye.security/wp2shell-defenders-guide/).*
