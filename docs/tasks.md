---
generated:
  by: Claude
  model: Sonnet 5.5
  effort: xhigh
  date: 2026-10-16
  edited: 2026-12-10
---

# Your to-dos

Things only you can do: outside this repo, in accounts Claude doesn't touch. Tick them off by deleting the line, or
moving it to **Done** with a date. Claude adds to this page whenever work leaves something for you.

## Open

- [ ] **Redeploy for the disk tuning, before Monday 00:00 UTC (2026-11-16)** (added 2026-11-13). Three changes are on
  `main` and not live: the journal capped at 200 MB (D60), the private forest keeping one publish (D61), and the
  workflow toolchains kept alive by GC roots (D62). Push this repo, then `ssh root@<droplet IP> systemctl start
  ddm-rebuild`. **The deadline matters:** the toolchains are only rooted once the first deploy after the rebuild has run
  each workflow (a ddm change rebuilds every site, so it does), and a Monday GC before that collects them once more
  (the 40-minute rebuild again). Then check: `journalctl --disk-usage` is 200 MB or less (if not,
  `journalctl --vacuum-size=200M`); `ls /var/www/private/forest` shows one build and `current`; `nix-store --gc
  --print-roots | grep gcroots` lists the toolchains (`system-mkdocs`, `system-xslt`, ...); `df -h /` has more than the
  4.5 GB free of 2026-11-13 (about 1.8 GB should come back). On Tuesday, after the GC: the same roots are still listed
  and the next forest build takes minutes, not 40.
- [ ] **Check the private twins after the next redeploy** (added 2026-11-13, D63). Every public `cathe.dev` host now
  has a private twin with `the.` inserted, and the old `the.cathe.dev/devlog/`, `/sites/` and `/membranes/` are gone
  (no redirects). It needs no new account step: `*.the.cathe.dev` already resolves to the tailnet address (checked
  2026-11-13), and the redeploy below builds the Caddyfile. From a tailnet device, once `ddm-rebuild` has finished:
  `https://devlog.the.cathe.dev/`, `https://sites.the.cathe.dev/` and `https://ddm.the.cathe.dev/` should load (the
  first TLS handshake waits for Caddy to get the `*.the.cathe.dev` certificate, up to a minute), and from a device off
  the tailnet they should fail to connect. If Cloudflare's `*.the` record is proxied (orange cloud), switch it to
  DNS only; those names must not go through the proxy.
- [ ] **Redeploy the droplet: the kitty terminfo entry and the `out` pruning** (added 2026-11-13). Two changes are on
  `main` and not live. (1) `ssh root@<droplet IP>` from kitty gave `unknown terminal type` for `clear`, `tput` and
  anything built on ncurses (nano, for one), because the droplet has no `xterm-kitty` entry (nixpkgs' ncurses has
  `kitty` only) and ssh forwards `TERM` but not kitty's `TERMINFO`; `nix/hosts/droplet/default.nix` now installs the
  entry system-wide (root is the only login). (2) `ddm` kept every build in `work/out` for ever (D58); it now keeps the
  newest of each view. `ddm-rebuild` failed twice on 2026-11-13 because the disk was full, so neither is live. Claude
  freed the space by hand on the droplet (the stale builds, and the opam switch's build directories): 16 GB of 24 GB
  used, 7.5 GB free. Now: push this repo, then `ssh root@<droplet IP> systemctl start ddm-rebuild`. It also brings in
  whatever else on `main` is not live yet (see the membranes and devlog items below). Check, from kitty:
  `ssh -t root@<droplet IP> clear` prints no error and `ssh -t root@<droplet IP> tput colors` gives 256 (`-t`
  matters: without a pty `TERM` is empty). Then, after the next `ddm-deploy` has built something,
  `ls /var/lib/ddm/work/out/*/*` should list one build per view (two where the newest build was not the published
  one), not a growing list.
- [ ] **Finish removing `ocaml-demos`' legacy deploy Action** (added 2026-11-12). Its push on 2026-11-12 failed at
  the `Create subdomain directory on server` step (`unable to authenticate`): the workflow still logged in to the old
  droplet with the `WEBSERVER_*` secrets (set 2026-05-12), and the NixOS droplet lets only your own key in, as root.
  It had nothing to do with the opam changes in that push. ddm already builds this repo (it is the `ocaml` submodule
  of `demos`) and serves it at `demos.cathe.dev`, so the Action is redundant. Claude removed the workflow and merged
  it locally (`5b8a7e2`, in `~/Documents/git/thecathe/demos/ocaml`), but the session's permission checks blocked both
  the push and the secret deletion, so they are left to you:
  1. `git -C ~/Documents/git/thecathe/demos/ocaml push origin main`. Do this first: the pushed commit has no workflow,
     so no run starts.
  2. Delete the secrets `WEBSERVER_IP`, `WEBSERVER_USER`, `WEBSERVER_SSH_PRIVATE_KEY` and `WEBSERVER_SSH_PASSPHRASE`,
     and the variable `SITE`, from `thecathe/ocaml-demos` (Settings, Secrets and variables, Actions; or
     `gh secret delete <name> -R thecathe/ocaml-demos` and `gh variable delete SITE -R thecathe/ocaml-demos`).
  3. The live `demos.cathe.dev` was last built on 2026-11-09; `demos` already points at the new commit (`7e3a654`),
     so `ssh root@<droplet IP> systemctl start ddm-force@demos` publishes it. Afterwards `demos` shows its `ocaml`
     submodule as moved by the merge commit; bumping the pointer is optional, since the removed file is not part of
     the built site.

- [ ] **Publish the membranes curricula** (added 2026-11-09). `membranes.the.cathe.dev` (D63) is built and checked locally
  (the three pages and an index, no PDFs, under the yellow header) but not live. Once the `site/membranes-curricula`
  branch here and `docs/publish-curricula` in `thecathe/membranes` (which ddm builds from its `main`) are merged:
  push `thecathe/membranes` first, then this repo, then `ssh root@<droplet IP> systemctl start ddm-rebuild` (a new
  mount changes the Caddyfile, which is built with the system). From the tailnet, check that the page lists the three
  pages and that `sites.the.cathe.dev` shows `membranes-curricula` as private.

- [ ] **Redeploy the server, then check the devlog** (added 2026-10-22, reworded the same day). The live
  `devlog.cathe.dev` still serves a build from before the AI-generated marker and the private-by-default change: it
  has no yellow header, and it still shows pages that are now private. A push doesn't update the server's `ddm` or
  its scripts; `ddm-rebuild` does, and it is started by hand (runbook, "Going live"). After pushing `thecathe/webserver`
  and then `thecathe/devlog`:
  `ssh root@<droplet IP> systemctl start ddm-rebuild`, then, once it has finished,
  `systemctl start ddm-force@devlog`. Watch `journalctl -u ddm-rebuild -u ddm-deploy`; if the old site stays up, the
  devlog's error is in `/var/lib/ddm/work/state.json`. Then check that `devlog.cathe.dev` is a home page listing only
  *Funding and spend control* (every other devlog page is a 404; purge Cloudflare's cache if old ones still appear)
  and that `devlog.the.cathe.dev` shows everything, each page under the sticky yellow header.
- [ ] **Delete the old `WEBSERVER_*` GitHub secrets** in this repo's settings (added 2026-10-22). They are harmless,
  and nothing uses them since the `deploy-dots` Action was removed.
- [ ] **Opt more devlog pages in, if you want any public** (added 2026-10-22): list a path or glob in the devlog's
  `publish.yaml` (`a/*.md` is one folder, `a/**` everything below it), after reading the pages with the devlog's `publishing.md`
  in mind. Only *Funding and spend control* is listed today.
- [ ] **Read `port-watch` after a week or two** (added 2026-10-18), on the droplet (runbook, "Who knocks on the
  public address"). Then decide on SSH over the tailnet only, a tunnel, or a new address (D55 says what to look
  for). It starts counting after the next rebuild.
- [ ] **Reset other clones of this repo** (added 2026-10-18), e.g. on the laptops: the history was rewritten, so
  `git fetch && git reset --hard origin/main` (after checking they hold nothing unpushed). Optionally, ask GitHub
  Support to purge cached views of the old commits; nothing links to them any more.
- [ ] **Keep `thecathe/devlog` private** (added 2026-10-18). Its public site is built from it with `publish.yaml`
  (D54); the repo and its history keep everything.
- [ ] **Update links to `cathe.work`** before it lapses (D20): CV PDFs, profiles, email signatures, GitHub bios,
  papers.
- [ ] **Activate the new global Claude rules** (design write-ups, AI-content marking) by rebuilding/switching from
  `thecathe/dots` (merged there as `441d40d`).
- [ ] **Decide what `cathe.dev` shows** (added 2026-10-16). It lands on the forest's `@cathe` page (D7), which
  is yours to write.
- [ ] **For M7: DNS for the private domain** (added 2026-10-17). `the.cathe.dev` and `*.the.cathe.dev` point at
  the droplet's **tailnet** IP (100.x). Decide whether these go in public Cloudflare DNS or only in Tailscale split
  DNS (see open questions, "Infrastructure"). Nothing to do until the droplet runs NixOS.

  If Caddy can't get certificates with an account token, make a user token instead (My Profile → API Tokens), with
  the same zones and permissions. It goes in `secrets/cloudflare.age` as `CLOUDFLARE_API_TOKEN=<token>`
  ([runbook](usage/operations.md#installing-once-per-wipe), step 1), never in plain text.
- [ ] **Tag the rest of the forest `public`** (added 2026-10-18), deliberately, tree by tree or with
  `trees/public/` (D51). Today only `index`, `cv`, `@jpears` and `@cathe` are public, so the entry pages ddm
  serves for `indimo`, `mebi` and projects are empty or missing until their trees are tagged. The survey of what
  *was* public under the old rule is in `.ddm/forest-survey.md` (local only).
- [ ] **Before going live: read the generated robots.txt files** (added 2026-10-18):
  `nix develop -c bin/ddm caddyfile` shows every host's, or `curl https://<host>/robots.txt` once live. The
  crawler lists are in `sites.yaml` under `robots:` (D50).
- [ ] **Decide membranes' dune version** (added 2026-10-17). membranes declares `(lang dune 3.24)`, but Rocq 9.2.0
  (mebi_plugin) needs dune below 3.24, so the two can't share the OCaml docs pool. If membranes uses nothing from
  dune 3.24, lowering it to `(lang dune 3.23)` (and regenerating `membranes.opam`) lets it join: uncomment it in
  `sites.yaml`. Otherwise it waits for a Rocq release that allows newer dune.

- [ ] **PhD: a Project?** (added 2026-10-17). `trees/project/phd.tree` has both `\taxon{Project}` and
  `\taxon{Summary}` commented out, so I left it; indimo and mebi are now Projects.
- [ ] **Follow the `demos` repository's rename on the droplet** (added 2026-12-10). `thecathe/demos` is now
  `thecathe/group-demos` (it became a `group`), and `sites.yaml` names the new one for the `demos` site. Nothing is
  urgent: GitHub redirects the old name for clones and the API until a new repository takes it, so the site keeps
  building. When convenient: push this repo, then `ssh root@<droplet IP> systemctl start ddm-rebuild`, and check
  that `demos.cathe.dev` still builds (it was last built on 2026-11-09, so it may be stale for other reasons).

## Done

- [x] **Check the devlog publishes again after the links fix** (added and done 2026-11-13, you): you pushed and started
  `ddm-rebuild`, and confirmed the private devlog published. Claude's read-only check on the droplet agreed: both units
  finished `success` (the deploy took 7.5 minutes), the private devlog published at its newest commit for the first
  time since 2026-10-28, the `usage/spec` redirect example is as written, and no `site://` address is left in an
  attribute of any published page (D59).
- [x] **Push `main` and rebuild the droplet** (added 2026-10-18; done the same evening, at `8445848`): `systemctl start ddm-rebuild`. It brings the
  firewall that lets only Cloudflare reach the web ports (D53) and the devlog site (D54). Afterwards,
  `curl -m 5 http://<droplet address>/` from outside should time out, while the sites still load.
- [x] The May 2026 Cloudflare user token (`cfut_…`, from the old Caddyfile) deleted from My Profile; nothing used
  it any more. The server uses only the account token in `secrets/cloudflare.age` (you, 2026-10-18).
- [x] Old deploy secrets: none left in this repo or `demos`; `cloakaml`'s four and its `SITE` variable deleted,
  and its docs Action removed from `docs` and `main` (Claude, at your request, 2026-10-18). This missed
  `ocaml-demos`, the separate repo `demos` mounts as its `ocaml` submodule: its Action and secrets were still there
  (found 2026-11-12; see Open).
- [x] The leaked Cloudflare token scrubbed from this repo's history, force-pushed, and every quoted commit hash
  updated (Claude, at your request, 2026-10-18).
- [x] DNS: `test.the.cathe.dev` → the tailnet address, and a proxied `*.jpears.me` wildcard, which covers
  `cv.jpears.me` (you, 2026-10-18).
- [x] Pushed `ocaml-forester`, `vscode-forester` and the forest for the publish-by-tag rule (you, 2026-10-18).
- [x] GitHub token, encrypted as `secrets/github-token.age`; droplet resized to 2 GB (you, 2026-10-18).
- [x] NixOS installed on the droplet, joined to the tailnet (you and Claude, 2026-10-18).
- [x] Cloudflare token, encrypted as `secrets/cloudflare.age` (you, 2026-10-18).
- [x] Install in place on the existing droplet, no trial droplet (you, 2026-10-18), resizing it to 2 GB first (CPU and RAM only).
- [x] Moved the checkout to `~/Documents/git/thecathe/webserver` (you, 2026-10-18).
- [x] Tailscale in `dots`, and the machines rebuilt (you, 2026-10-18).

- [x] Moved `cathe-org/dots` to `thecathe/webserver` (you, 2026-10-18); Claude pushed `main` there.

- [x] Tailscale login `thecathe@github` (you, 2026-10-18), now `services.ddm.tailnetOwner`.
- [x] Droplet size (you, 2026-10-18): Basic, 1 GB RAM, 25 GB disk, 1 vCPU.

- [x] Project taxons on `indimo` and `mebi` (Claude, 2026-10-17).
- [x] People private by default: unpublished taxa in the fork (Claude, 2026-10-17).
- [x] How `@jpears` and `@cathe` stay public: answered by D39 and D42 (2026-10-17).
- [x] Looked at the preview (you, 2026-10-17).
- [x] Pushed `ocaml-forester`, `vscode-forester` and the forest, with the forest's pins bumped (you, 2026-10-17).

- [x] Told Claude the session's effort level (`medium`), 2026-10-17.
