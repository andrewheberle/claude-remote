# Headless Claude Code dev environment, driven through Remote Control.
# Tools live outside /home/dev, because a volume is mounted there at runtime.

ARG NODE_VERSION=26
ARG GO_VERSION=1.27
ARG GOLANGCI_LINT_VERSION=latest

FROM node:${NODE_VERSION}-trixie AS node
FROM golang:${GO_VERSION}-trixie AS go
FROM golangci/golangci-lint:${GOLANGCI_LINT_VERSION} AS golangci-lint
FROM goreleaser/goreleaser:latest AS goreleaser
FROM oven/bun:1 AS bun

# buildpack-deps already has git, curl, gcc, make and common -dev libraries
FROM buildpack-deps:trixie

RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
 && chmod 0644 /usr/share/keyrings/githubcli-archive-keyring.gpg \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      bash-completion bind9-dnsutils fd-find fuse3 gh git-lfs iproute2 \
      iputils-ping jq less libfuse3-dev locales lsof man-db nano \
      netcat-openbsd openssh-client pkg-config procps python3 python3-venv \
      ripgrep rsync shellcheck sqlite3 sudo tmux tree unzip vim zip \
 && ln -s /usr/bin/fdfind /usr/local/bin/fd \
 && sed -i 's/^#\s*user_allow_other$/user_allow_other/' /etc/fuse.conf \
 && grep -qx user_allow_other /etc/fuse.conf \
 && rm -rf /var/lib/apt/lists/*

COPY --from=node /usr/local/bin/ /usr/local/bin/
COPY --from=node /usr/local/lib/node_modules/ /usr/local/lib/node_modules/
COPY --from=node /usr/local/include/node/ /usr/local/include/node/
COPY --from=go /usr/local/go/ /usr/local/go/
COPY --from=golangci-lint /usr/bin/golangci-lint /usr/local/bin/
COPY --from=goreleaser /usr/bin/goreleaser /usr/local/bin/
COPY --from=bun /usr/local/bin/bun /usr/local/bin/
RUN ln -sf bun /usr/local/bin/bunx \
 && rm -f /usr/local/bin/docker-entrypoint.sh \
 && npm install -g pnpm && npm cache clean --force

COPY --chmod=0755 cc-setup /usr/local/bin/cc-setup

# UID/GID 1000 matches the host user, so bind-mounted files keep sane ownership
ARG UID=1000
ARG GID=1000
RUN groupadd -g ${GID} dev \
 && useradd -m -u ${UID} -g ${GID} -s /bin/bash dev \
 && echo 'dev ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/dev \
 && chmod 0440 /etc/sudoers.d/dev \
 && install -d -o dev -g dev /workspace

USER dev
ENV LANG=C.UTF-8 \
    EDITOR=nano \
    NPM_CONFIG_PREFIX=/home/dev/.local \
    PATH=/home/dev/.local/bin:/home/dev/go/bin:/usr/local/go/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# Installed in $HOME: Docker copies it into the new home volume on first run,
# and Claude Code's auto-updates then persist there.
RUN curl -fsSL https://claude.ai/install.sh | bash && claude --version

WORKDIR /workspace
CMD ["claude", "remote-control", "--spawn", "same-dir"]
