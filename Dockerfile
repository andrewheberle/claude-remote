# Headless Claude Code dev environment, driven through Remote Control.
# Tools live outside /home/dev, because a volume is mounted there at runtime.

FROM node:26.15.1-trixie@sha256:92161bd46fb90ae229ff170d73c37f231bb152f52d2264b72b8ac5d00c760f21 AS node
FROM golang:1.27.5-trixie@sha256:9e90ede802d84ae4c908cea5ebd9751386bd5c925d94e51c45b38844341e4e50 AS go
FROM golangci/golangci-lint:v2.16.0@sha256:8e228091f8898f4c47250baee41ec2a45efe3a4e8d34872a3d041b05ce86ff93 AS golangci-lint
FROM goreleaser/goreleaser:v2.20.6@sha256:c936fa7223dad39e2f0dfee643bfc14d14a55acc96ae8a7bc68f02633e24a223 AS goreleaser
FROM oven/bun:1.5.0@sha256:01967713f1169462f5d7a800801b3371a1061262bb44b9425a9049cee5d8eed8 AS bun

# buildpack-deps already has git, curl, gcc, make and common -dev libraries
FROM buildpack-deps:trixie@sha256:9ee2912b56201d736f585ef31f2ded84cd003b072c500d771d754d02c7f66dcc

LABEL org.opencontainers.image.source=https://github.com/andrewheberle/claude-remote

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
      ripgrep rsync shellcheck sqlite3 tmux tree unzip vim zip \
 && ln -s /usr/bin/fdfind /usr/local/bin/fd \
 && sed -i 's/^#\s*user_allow_other$/user_allow_other/' /etc/fuse.conf \
 && grep -qx user_allow_other /etc/fuse.conf \
 && rm -rf /var/lib/apt/lists/*

# FlareFS's stress suite
RUN apt-get update \
 && apt-get install -y --no-install-recommends gdb libacl1-dev stress-ng \
 && rm -rf /var/lib/apt/lists/*

# What Playwright's Chromium needs to run headless. Projects download the
# browser itself into the home volume, at the version their Playwright wants.
# The libraries are its own list for Debian 13 ("debian13-x64" in
# playwright-core), as "playwright install --with-deps" would need root.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      fonts-liberation fonts-noto-color-emoji libfontconfig1 libfreetype6 \
      libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 \
      libcairo2 libcups2t64 libdbus-1-3 libdrm2 libgbm1 libglib2.0-0t64 \
      libnspr4 libnss3 libpango-1.0-0 libx11-6 libxcb1 libxcomposite1 \
      libxdamage1 libxext6 libxfixes3 libxkbcommon0 libxrandr2 \
 && rm -rf /var/lib/apt/lists/*

COPY --from=node /usr/local/bin/ /usr/local/bin/
COPY --from=node /usr/local/lib/node_modules/ /usr/local/lib/node_modules/
COPY --from=node /usr/local/include/node/ /usr/local/include/node/
COPY --from=go /usr/local/go/ /usr/local/go/
COPY --from=golangci-lint /usr/bin/golangci-lint /usr/local/bin/
COPY --from=goreleaser /usr/bin/goreleaser /usr/local/bin/
COPY --from=bun /usr/local/bin/bun /usr/local/bin/

# renovate: datasource=npm depName=pnpm
ARG PNPM_VERSION=12.30.1
RUN ln -sf bun /usr/local/bin/bunx \
 && rm -f /usr/local/bin/docker-entrypoint.sh \
 && npm install -g "pnpm@${PNPM_VERSION}" && npm cache clean --force

COPY --chmod=0755 entrypoint cc-setup /usr/local/bin/

# UID/GID 1000 matches the host user, so bind-mounted files keep sane ownership.
# There is no sudo: with compose.fuse.yaml, root in here could take over the host.
ARG UID=1000
ARG GID=1000
RUN groupadd -g ${GID} dev \
 && useradd -m -u ${UID} -g ${GID} -s /bin/bash dev \
 && install -d -o dev -g dev /workspace

USER dev
ENV LANG=C.UTF-8 \
    EDITOR=nano \
    NPM_CONFIG_PREFIX=/home/dev/.local \
    PATH=/home/dev/.local/bin:/home/dev/go/bin:/usr/local/go/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

WORKDIR /workspace
ENTRYPOINT ["entrypoint"]
CMD ["claude", "remote-control", "--spawn", "same-dir"]
