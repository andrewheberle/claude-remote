# claude-remote

A container for running [Claude Code](https://code.claude.com/docs) on your own machine and driving it from the Claude app, through Remote Control. It has Go, Node, Bun, Python, the GitHub CLI and common build tools, and the libraries Playwright's Chromium needs.

The image is `ghcr.io/andrewheberle/claude-remote`, for amd64. Claude Code isn't in it: the container installs it into the home volume the first time it starts, and it updates itself from there.

CodeRabbit's CLI isn't in it either. `cc-setup` offers to install it into the home volume and sign you in. To add it to a container that's already set up, run its [install script](https://docs.coderabbit.ai/cli) there.

## Set it up

You need Docker with Compose, and a claude.ai subscription.

```bash
git clone https://github.com/andrewheberle/claude-remote && cd claude-remote
docker compose run --rm claude cc-setup   # signs in to Claude and GitHub, once
docker compose up -d
```

Settings go in a `.env` file beside `compose.yaml`:

| Setting | Default | What it does |
|---|---|---|
| `NAME` | `claude-remote` | The container's hostname, which the Claude app shows in session names |
| `WORKSPACE` | a Docker volume | A host folder to mount at `/workspace` |
| `PERMISSION_MODE` | `auto` | Claude Code's permission mode |
| `TZ` | `UTC` | The time zone |
| `IMAGE` | `ghcr.io/andrewheberle/claude-remote:latest` | The image, to pin or roll back |
| `COMPOSE_FILE` | `compose.yaml` | Set to `compose.yaml:compose.fuse.yaml` for FUSE |

### More than one copy

Give each copy its own `NAME`, so you can tell their sessions apart in the Claude app. Copies on the same Docker host also need their own `COMPOSE_PROJECT_NAME`, or they share one container and its volumes:

```bash
NAME=claude-flarefs
COMPOSE_PROJECT_NAME=claude-flarefs
```

The name applies once the container is recreated, so sessions started before then keep the old one.

### FUSE

FUSE mounts need the `SYS_ADMIN` capability and no AppArmor profile, so root in the container could take over the host. It's off unless you load `compose.fuse.yaml`.

Whether or not it's on, the `dev` user can't become root: there's no sudo. When you need root, use the host: `docker compose exec -u root claude bash`. What you install that way is gone once the container is replaced, so add lasting tools to the `Dockerfile`.

## Update it

Replacing the container stops every session in it, so do this when none is working:

```bash
git pull
docker compose pull
docker compose up -d
```

Sign-ins, settings, sessions and caches are in the home volume, and stay.

Every merge to `main` publishes `latest` and a tag for its commit, `sha-` and the first 12 characters. To roll back, set `IMAGE` to an earlier one and run `docker compose up -d`.

## Build it

```bash
docker build -t claude-remote:test .
test/image.sh claude-remote:test
IMAGE=claude-remote:test docker compose up -d   # to run it
```

The test starts the image through the compose files, with volumes of its own that it removes. It checks the tools, Chromium and a FUSE mount, so it needs `/dev/fuse`.
