# AGENTS.md

## Project overview

The container image that Claude Code sessions run in, driven through Remote Control. `README.md` covers using it. You may well be running inside it, where there is no Docker: CI is then the only place a change gets built and tested.

FlareFS (`andrewheberle/flarefs`) is developed in this container, so its `AGENTS.md` checks have to run here. That's why the image has `stress-ng`, Chromium's libraries and FUSE.

## Checking a change

- `shellcheck cc-setup entrypoint test/*.sh`, with `--shell=bash` for the tests without a shebang.
- With Docker: `docker build -t claude-remote:test . && test/image.sh claude-remote:test`.
- Without it: push, and wait for the PR's `image` check, which runs the same.

A new tool needs a line in `test/tools.sh`. If it only counts as working once it does something, as Chromium and FUSE do, give it a test script of its own.

## Conventions

- **Everything outside `/home/dev`.** A volume is mounted there, and Docker copies the image's content into it only when the volume is new, so a tool put there never reaches an existing one.
- **No root for `dev`.** With `compose.fuse.yaml`, root in the container could take over the host, and agents here work unattended on text from public repos. Keep sudo and any other route to root out. A tool that needs root to install goes in the `Dockerfile`.
- **Claude Code stays out of the image.** Its licence doesn't let us redistribute it. `entrypoint` installs it into the home volume.
- **CodeRabbit's CLI stays out too**, as its terms don't allow it either. `cc-setup` offers to install it into the home volume.
- **Versions are pinned**, base images by digest too, and Renovate moves them. It makes every dependency update: Dependabot is there only for its alerts, so there's no `dependabot.yml`. A version outside a `FROM` line needs a `# renovate:` comment above it. Debian packages aren't pinned: each build takes the current ones.
- **golangci-lint, GoReleaser and Go** match the versions FlareFS pins in `.github/workflows/client.yml` and `client/go.mod`. A different linter version finds different things from its CI.
- **Playwright's browser isn't in the image**, as each project wants its own version. Only its libraries are.
- Plain hyphens rather than em dashes, in docs, comments and messages.

## Pull requests and publishing

- PRs are squash merged with a conventional commit title (`feat:`, `fix:`, `ci:`, `docs:`).
- A merge to `main` publishes to `ghcr.io/andrewheberle/claude-remote` at once, as `latest`. There are no releases.
- The user applies a new image from the host, as it stops every running session. An agent can't do it from inside.

## Boundaries

- Keep secrets out: the repo and the image are public. Sign-ins belong in the home volume, through `cc-setup`.
- Keep each change to its task. Mention unrelated problems in your summary.
