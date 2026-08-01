# Laura's Tech Blog

A self-hosted [Hugo](https://gohugo.io/) blog. Notes on Linux, self-hosting, and
debugging things from first principles.

## Run locally

```bash
hugo server -D      # -D includes draft posts
```

Then open http://localhost:1313/. The server live-reloads as you edit.

## Write a post

```bash
hugo new content posts/my-post.md
```

New posts start with `draft: true` in the front matter. Flip it to `false` (or
delete the line) when you are ready to publish.

## Build for deploy

```bash
hugo            # outputs the static site into ./public/
```

`public/` is git-ignored; it is a build artifact. To deploy, copy `public/` to
your web server (e.g. rsync to the VPS behind nginx/Caddy):

```bash
hugo && rsync -avz --delete public/ user@your-vps:/var/www/blog/
```

Set the real domain in `hugo.toml` (`baseURL`) before the first real build.

## Layout

```
content/          posts and pages (Markdown)
  posts/          blog posts
layouts/          minimal built-in theme (swap for a real theme later)
static/           served as-is: css/ styles, plus downloadable files
                  (e.g. wifi-diagnose.sh -> /wifi-diagnose.sh)
```

## Theme

This uses a tiny hand-rolled theme in `layouts/` so it works with zero external
dependencies. To use a community theme later, install it under `themes/` and set
`theme = "..."` in `hugo.toml`; the local `layouts/` will override it where they overlap.
