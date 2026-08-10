---
title: "Decentralized Comms"
date: 2026-07-12
draft: true
tags: ["xmpp", "rss", "decentralization", "self-hosting", "indieweb"]
summary: "A short primer on the open protocols I use to communicate, and why I trust a standard over an app."
---

I run my own infrastructure, and I have a soft spot for tools I can actually understand and control. Communication is no exception. Given the choice, I reach for open protocols over proprietary apps, for the same reason I like to debug from first principles: I would rather know how a thing works than hope the company behind it keeps behaving.

So this is a short primer, not a sales pitch. What "decentralized communication" means, and the two protocols I lean on most, with enough to get you started.

## What makes something "decentralized"

A protocol is just a shared language. A decentralized one is a language that many independent servers speak, so no single company owns the network. You pick a server you trust, or run your own, and you can still reach everyone else on it. If an operator misbehaves, you leave and take your identity with you. The network outlives any one of them.

You already use protocols like this. Two familiar cases make the distinction clear:

- **Email** is the classic one. Your Gmail can write to my self-hosted inbox without either of us thinking about it, because email is a protocol, not a company.
- **SMS**, regular texting, is a protocol too. It is a telecom standard, which is why any phone on any carrier can text any other. It is interoperable, though it is run by the carriers rather than something you would host yourself.

On the contraty:

- **iMessage** is *not* an open protocol. It is Apple's private service, Apple devices only. The moment you text someone without an iPhone, iMessage cannot reach them, so your phone quietly falls back to SMS and the bubble turns green. That green bubble is a walled garden showing you its fence.

That is the whole spectrum: open protocols anyone can join and even self-host, versus closed services a single company owns, along with your account, your contacts, and the reach of everything you say.

## XMPP, a quick 101

**What it is:** an open, federated chat protocol. Think of it as email's real-time cousin. Because it is a standard rather than a single app, many different clients and servers all talk to each other.

**How it works:** you get an account on any XMPP server. Your address, called a JID, looks just like an email address: `you@someserver.org`. You use whatever client app you prefer, and you can message anyone on any other server.

**Getting started:**

1. Pick a public server and make an account, or self-host one if that is your thing.
2. Install a client. Conversations (Android), Monal (iOS), and Dino or Gajim (desktop) are all good places to start.
3. Add people by their JID, the same way you would add an email address.
4. Turn on OMEMO for end-to-end encryption, and you are set.

## RSS, a quick 101

**What it is:** a standard format for following a website without an account. No login, no algorithm deciding what you get to see.

**How it works:** a site publishes a small feed file listing its latest posts. You subscribe to that feed in a reader, and new posts show up on their own. You are following the site directly, not a platform's guess about what you want.

**Getting started:**

1. Install a feed reader. NetNewsWire, Feedly, and Thunderbird all work well.
2. Paste in a site's feed URL. It is often linked on the page, or lives at a predictable path like `/index.xml`.
3. That is the whole setup. New posts arrive on their own, and you can unsubscribe anytime with nobody asking why.

This blog's feed lives at [/index.xml](/index.xml), if you would like to follow along.

## Where to find me

None of this requires you to sign up for a platform or hand an algorithm one more thing to chew on. If you want to reach me, you can, on your own terms:

- **XMPP** (my preferred): [me@REPLACE-ME.org](xmpp:me@REPLACE-ME.org)
- **Email**: [laura@longgone.dev](mailto:laura@longgone.dev)

Say hello anytime.
