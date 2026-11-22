---
generated:
  by: Claude
  model: Sonnet 5.5 and Opus 5.5
  effort: unrecorded and medium
  date: 2026-10-16
  edited: 2026-11-22
---

# Site spec (v2)

!!! info "Status: validated, buildable and publishable locally"
    `sites.yaml` is loaded and validated by `ddm check` (M1). `bin/ddm build` builds any site (M2), and
    `bin/ddm preview` publishes and serves them locally (M3a). Nothing is live until the server exists (M5–M7).
    Names may still change; see [open questions](../design/open-questions.md#spec-naming).

The spec has nine top-level keys (the `Spec` struct in `ddm/internal/spec/spec.go`):
- **system**: where the server's own config comes from;
- **paths**: where ddm keeps things;
- **domains**, and the **private_domain** where private mounts live;
- **taxa**: the vocabulary used to classify sites;
- **nav**: the links in the shared toolbar;
- **robots**: the crawler policy;
- **workflows**: reusable build recipes;
- **sites**: repo + workflow + where it's mounted.

## Checking it

```sh
nix develop -c bin/ddm check   # valid? one-line summary
nix develop -c bin/ddm sites   # every mount: host, path, site, view, workflow, access
```

Every problem is reported at once, one per line, each naming exactly where it is (e.g.
`sites.ddm.mounts[0]: host "ddm.cathe.work" is not under any declared domain`). Unknown keys are errors, so a typo
like `reop:` fails instead of being silently ignored.

## The current spec

This is the repo's real `sites.yaml`, included verbatim:

```yaml
--8<-- "sites.yaml"
```

## Fields

### `system`

| Field | Default | Meaning |
|---|---|---|
| `flake` | none | The flake ddm rebuilds the server from. ddm always pins the exact commit it saw, never a branch. |
| `host` | none (required if `flake` is set) | Which `nixosConfigurations.<host>` to switch to. |
| `poll` | `10m` | How often to check this repo and every site repo for new commits. Durations: `90s`, `10m`, `1h30m`, or whole days and weeks, `1d`, `2w`. |
| `cooldown` | `0` (none) | The default for every site's `cooldown`. |

### `paths`

| Field | Default | Meaning |
|---|---|---|
| `work` | `/var/lib/ddm/work` | Site checkouts and scratch build output. |
| `www` | `/var/www` | Publish root: `<www>/<view>/<site>/<sha>/` plus a `current` symlink. |
| `caddyfile` | `/var/lib/ddm/Caddyfile` | Unused since D45: the server's Caddyfile is built with the system. |

### `domains`, `private_domain`, `taxa`

`domains` lists the apex domains ddm may publish under. Every mount's host must be a domain or a subdomain of one.
A stale `cathe.work` mount is therefore an error, and so is a lookalike such as `notcathe.dev`.

`private_domain` (here `the.cathe.dev`) is where **private** mounts live. It must sit under one of the `domains`.
It and its subdomains resolve to the server's tailnet address, so:
- every `access: private` mount must be on the private domain or a subdomain of it;
- every public mount must be off it.

A private site can therefore never end up on a public host by a typo, and a public one can never be hidden by
accident.

**Private twins (D63).** Every public mount on a host under `cathe.dev` has a private twin: the same host with the
private domain's extra label inserted (`docs.cathe.dev` → `docs.the.cathe.dev`, `cathe.dev` → `the.cathe.dev`), with
the same path and entry. ddm adds them when it reads the file, so you don't write them; `ddm sites` lists them, and
the private site map marks them "private twin of …".
- A twin serves the site's `private` view if it has one, else the same build as the public mount, behind the gate.
  To make a twin show something different, give the site a `private` view.
- A mount you write at a twin's address replaces the derived one. Another site's mount there is an error.
- Mounts on other domains (`jpears.me`) have no twin.
- A mount only the tailnet should see, with no public side, is written out in full, as `membranes.the.cathe.dev` is.

`taxa` declares the vocabulary that sites may classify themselves with. It drives the `sites.cathe.dev` directory, and `docs.cathe.dev` lists the `docs` taxon.
If `taxa` is omitted, any taxon is accepted.

### `robots`

Every host serves a `robots.txt` that ddm generates from the spec (D50). Crawlers read it and, if they are
well behaved, follow it; it doesn't enforce anything.

| Field | Meaning |
|---|---|
| `training` | User agents of AI-training crawlers (`GPTBot`, `CCBot`, …). Refused everywhere. |
| `assistants` | User agents of AI assistants fetching a page because someone asked (`ChatGPT-User`, `Claude-User`, …). Refused except on sites with `assistants: true`. |

Every other crawler, search engines included, follows each mount's `search` (below). Each file also carries a
[Content Signals](https://contentsignals.org/) line (`search=…, ai-input=…, ai-train=no`) saying the same.
Private hosts refuse every crawler and send `X-Robots-Tag: noindex, nofollow`. See one with
`curl https://<host>/robots.txt`, or `bin/ddm caddyfile` for all of them.

### `nav`

The toolbar's links, shown at the top of every published page, in order:

```yaml
nav:
  - { title: cathe.dev, link: "mount://cathe.dev/" }
  - { title: site map, link: "mount://sites.the.cathe.dev/" }
```

`link` is `site://name/path`, `mount://host/path` or an `https://` URL. A link to a private mount only appears on
private pages. Besides these links, the toolbar shows the same page in the site's other views and what the page was
built from; see [operations](operations.md#the-toolbar).

### `workflows.<name>`

| Field | Meaning |
|---|---|
| `env.flake` | Where build tools come from. `"{{repo}}"` is the site repo's own devShell, and `"{{system}}"` (or `"{{system}}#name"`) a devShell of this repo. Steps run inside `nix develop <ref> -c`, and the toolchain is kept alive by a GC root in the site's cache (`<cache>/gcroots/`, D62), so the weekly `nix-gc` does not delete what the next build needs. Omit it for steps that need no tools. |
| `params` | Defaults, which a site or view can override. Substituted as `{{name}}`. |
| `steps` | Run in order. Each is **exactly one** of `run`, `builtin`, `use`, `output`. See [workflows](workflows.md). |
| `pool` | `false` | Build every site that uses this workflow (in the same view) **together**: each site's repo is synced as usual, all the checkouts are copied into one workspace, and the steps run once with `{{repo}}` set to it. The one result is served by every member's mounts. A member then needs no mounts of its own. See [workflows](workflows.md#pooled-workflows). |
| `root_only` | `false` | The output's links are root-absolute (forester's `base-url="/"`), so its sites can only be mounted at path `/`. A mount with any other `path` is an error. |

Validation checks:
- every `builtin` is one ddm knows (`mkdocs-config`, `site-directory`, `md-ssg`);
- every `use` names an existing workflow, and there are no `use` cycles (reported as e.g. `a → b → a`);
- `params` appear only on `builtin` steps.

Built-in variables: `{{repo}}` (the checkout), `{{system}}` (this repo at the applied sha), `{{out}}` (the scratch
output dir), `{{cache}}` (kept between builds), `{{view}}`, `{{site}}` (`@<workflow>` in a pooled build).

### `sites.<name>`

The **name** is how other sites link here (see [links between sites](#links-between-sites)). It must be lowercase
letters, digits and `-`, because it also becomes a directory name.

| Field | Default | Meaning |
|---|---|---|
| `repo` | none | `owner/name` on GitHub, a full clone URL, or an absolute path, cloned with the server's single read-only token. Omit it for generated sites (e.g. `docs`). |
| `branch` | `main` | |
| `workflow` + `params` | | Shorthand for a single `public` view. Use either this or `views`, not both. |
| `views.<view>` | | Several builds of the same repo, e.g. `public` / `notes` / `private`. Each needs a `workflow`, and may have `params` and `keep`: how many publishes of the view stay in the web root, the live one included (default 3; `1` for a large view that needs no rollback copy, such as the private forest, D61). |
| `mounts[]` | | Where outputs are served. At least one is required, except for a site built only by a pooled workflow: the pool's other mounts serve it. See below. |
| `access` | `public` | The default `access` for every mount of this site: `public` or `private`. A mount can override it. |
| `taxa` | | Classification, from the declared `taxa`. |
| `description` | | One line for the directory. |
| `cooldown` | `system.cooldown` | The least time between two builds for new commits, e.g. `0`, `1h`, `1d`, `1w`. A commit pushed during the cooldown waits; when it ends, the branch's latest commit is built, so a busy repo costs one build per cooldown. A pool uses its members' shortest. A change to the spec, this repo's tools or ddm rebuilds at once (D48). |
| `indexed` | `true` | `false` hides the site from the generated directories (`sites.cathe.dev`, `docs.cathe.dev`). Not about search engines: that's `search`. |
| `search` | `none` | What search engines may index on each public mount: `none`; `entry` (the mount's root and its `entry` page, plus the CSS, scripts and fonts they need); or `all`. A mount can override it. Private mounts are never indexed. |
| `assistants` | `false` | `true` lets the `robots.assistants` fetch every public mount of the site (D50: generated program docs only). |
| `generated` | none | Marks the site's pages as written by an AI: they get the yellow header (D56). A block, described [below](#generated-ai-generated-pages). |

### `mounts[]`

| Field | Default | Meaning |
|---|---|---|
| `host` | required | Must fall under a declared domain. |
| `path` | `/` | A prefix under the host, e.g. `guide/` → `/guide`. |
| `view` | `public` | Which of the site's views to serve. |
| `entry` | none | Where `/` redirects to, e.g. `/@jpears/`. Must start with `/`. |
| `access` | the site's `access` | `public`, or `private`: served only on the tailnet, and only to your Tailscale identity (see [architecture](../design/architecture.md#private-access)). Must match the host: private mounts on `private_domain`, public ones off it. |
| `search` | the site's `search` | `none`, `entry` or `all` for this mount (see above). Always `none` on a private mount. |

Each `host` + `path` may be mounted only once across the whole spec, whatever the view.

### `generated`: AI-generated pages

```yaml
sites:
  devlog:
    generated:                  # every page of the site
      by: Claude                # default; the rest is optional
      model: Opus 5.5
      effort: medium
  notes:
    generated:                  # only part of it, and only part of each page
      regions:
        - { paths: ["ai/**"], selector: "main article" }
      exclude: ["ai/drafts/**"]
```

A page the block covers gets a yellow header that stays at the top while you scroll, and a pale yellow tint (D56).
The header reads "Generated by Claude Opus 5.5 · effort: medium · first 2026-10-16 · last edited 2026-10-18",
with whatever of that is known.

| Field | Default | Meaning |
|---|---|---|
| `by` | `Claude` | Who wrote it. |
| `model`, `effort` | none (`effort` shows as `unrecorded`) | Defaults for the site's pages. |
| `date`, `edited` | none | `YYYY-MM-DD`: first generated, last edited. Usually left to each page. |
| `regions[]` | every page | Narrows the mark. `paths` are globs on a page's path in the published tree, with no leading `/`: `*` stays inside a directory, `**` crosses them. A mkdocs page `a/b.md` is `a/b/index.html`; the glob may name that or the directory (`a/b`). `selector` is a CSS selector for the part of the page to mark (the tint and the header go there); without it, the whole page. If the selector matches nothing, nothing is marked. |
| `exclude` | none | Globs of pages never marked by the block. |

**A page's own front matter wins.** A page that has

```yaml
generated:
  by: Claude
  model: Sonnet 5.5
  effort: medium
  date: 2026-10-22
  edited: 2026-10-22
```

is marked with those values, over the block's, and gets the dates a site-wide block can't know. It is marked even on a
site with no `generated` block. `generated: false` opts the page out. mkdocs sites get this from a hook
(`scripts/mkdocs_ddm_generated.py`) that `mkdocs-config` adds to the config it writes; a site with its own
`mkdocs.yml` lists the hook itself, as this repo's does. Forest pages don't pass front matter on yet (open questions),
and odoc output has only the site-level mark.

It is JavaScript, like the toolbar: ddm adds `/_ddm/ai.css` and `/_ddm/ai.js` to every page at publish, so
`mkdocs serve` doesn't show it; `ddm preview` does.

## Links between sites

In any source (a forest `.tree`, markdown, an odoc docstring), write

```text
site://<name>/<path>
```

for example [`site://cloakaml/`](site://cloakaml/) or [`site://forest/index/`](site://forest/index/): both links
in this sentence are written that way in this page's source.

When a build is **published**, every `site://` link in its HTML, XML, XSL, CSS, JS, JSON and SVG files becomes the
target's URL:
- **Same view first.** A private build links to the target's private view if it has one, and to its public view
  otherwise.
- **The first mount of that view is canonical**, so `site://forest/…` goes to `forest.cathe.dev`, the forest's first
  public mount.
- **Always absolute.** One build may be served on several hosts (the forest is on three), so a root-relative link
  could land on the wrong one.
- **Never public → private.** A publicly served build that links to a private mount fails, since the link would
  publish a private hostname.
- **Unknown names** are left as they are and reported, with the file, the line and the text just before the address.
  That is a warning, or an error with `--strict`, and always an error for prod.

**Where an address counts as a link** depends on the file type:
- **HTML** (`.html`, `.htm`): only in a tag, that is in an attribute value (`href`, `src`, a `style` with a `url()`),
  and in the content of a `<script>` or `<style>` element. Page text and comments are never links. So a page can show
  the syntax in a paragraph, a code span or a code block, written however you like, with nothing to escape, and the
  example stays exactly as written and is never reported. This is what makes `[text](site://…)` in markdown work:
  the converter turns it into an anchor, and the anchor's `href` is a tag. An anchor inside a `<code>` element is
  still a link.
- **XML, XSL, CSS, JS, JSON and SVG**: anywhere, if the address comes right after a quote or an opening bracket
  (an `href="…"`, a CSS `url(…)`, a JSON string). The same address after anything else is left alone.

mkdocs' full-text search index (`search/search_index.json`) is page text, so it is skipped. The reasons, and the
earlier rule this refines, are in
[D59](../design/record.md#d59-in-html-links-live-in-tags-scripts-and-styles-not-in-page-text-2026-11-13).

Links are resolved at publish time, not in a workflow step, because the result depends on where the build is
published. In a [local preview](operations.md#local-preview) the same link becomes
`http://cloakaml.cathe.dev.localhost:8080/`.

**From the forest, by redirect tree.** A tree such as `trees/site-cloakaml.tree` containing

```text
\title{cloakaml}
\taxon{Reference}
\meta{redirect}{[cloakaml docs](site://cloakaml/)}
```

lets every other tree link to cloakaml with an ordinary `[cloakaml](site-cloakaml)`. Verified on 2026-10-17 with a
test tree in both kinds of forest config:
- **`redirect` behaviour** (`forest-public.toml`, the public views): the tree isn't built, and every link to it
  becomes a link to cloakaml's docs.
- **`external` behaviour** (`forest.toml`, the private view): the tree is built, and its meta is shown as a link to
  cloakaml's docs.

Use the `[text](site://…)` form. The bare `\meta{redirect}{site://cloakaml/}` redirects correctly, but in the
private view its meta is shown as plain text, which isn't a link position, so it stays unrewritten.

ddm's own generated pages also use `mount://<host>/<path>`, which names one exact mount (the site map links every
address, not only the canonical one). It is resolved the same way.

This replaces the old `DomainLink{LinkTo, LinkPlaceholder, Path}` design: the placeholder becomes one fixed scheme,
so no per-link configuration is needed. Spike S1 confirmed that forester and mkdocs pass `site://` through
untouched. odoc is untested.
