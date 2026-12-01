# Pi coding agent sandbox.
FROM registry.fedoraproject.org/fedora:latest

RUN dnf upgrade -y && dnf install -y \
    git curl unzip which findutils diffutils less jq \
    vim glibc-langpack-en ncurses-term procps-ng \
    nodejs24-devel nodejs24-npm pnpm \
    gcc-c++ make \
    ripgrep fd-find python3 \
    && dnf clean all

ENV LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
ENV PATH="/root/.local/bin:/usr/local/bin:${PATH}"

# Git identity for commits made inside the container. No credentials exist here.
RUN git config --system user.name "sandpi" \
    && git config --system user.email "sandpi@localhost" \
    && git config --system init.defaultBranch main \
    && git config --system safe.directory "*" \
    && git config --system alias.st status

# No WORKDIR: sandpi sets it to whatever directory you launched from.
RUN chmod 700 /root

# Always install the latest Pi release. PI_REFRESH changes on every
# `sandpi --build`, so the cached npm layer cannot keep an old release.
# Pin a version with: sandpi --build with SANDPI_PI_VERSION=1.2.3.
ARG PI_VERSION=latest
ARG PI_REFRESH=0
RUN echo "Refreshing Pi (${PI_REFRESH})" \
    && npm install -g --ignore-scripts "@earendil-works/pi-coding-agent@${PI_VERSION}" \
    && pi --version \
    && npm cache clean --force
