# syntax=docker/dockerfile:1
#
# unity-code-server
# -----------------
# An image based on linuxserver/code-server that can read, navigate and edit the
# C# code of a Unity project that lives on a Windows host.
#
# What this image adds on top of linuxserver/code-server:latest:
#   * .NET SDK 10                     -> MSBuild + runtime for the Roslyn language server
#   * DotRush extension (Open VSX)     -> C# IntelliSense / navigation / diagnostics
#   * Unity CLI                        -> official `unity` command on PATH
#                                         (https://unity.com/install.sh, pinned version)
#   * UnityLinuxFix.targets            -> rewrites the absolute Windows paths that Unity
#                                         writes into *.csproj so MSBuild can resolve
#                                         UnityEngine/UnityEditor references on Linux
#   * first-run init script            -> seeds settings and enables DotRush in /config
#
# The Unity project, the Unity editor data and all machine-specific values are
# injected at run time (see docker-compose.yml / .env). Nothing about the host is
# required at build time.

FROM linuxserver/code-server:latest

# .NET SDK channel required by DotRush (needs .NET 10 or newer).
ARG DOTNET_CHANNEL=10.0
# DotRush version published on Open VSX (https://open-vsx.org/extension/nromanov/dotrush),
# plus the SHA-256 of its VSIX. When bumping the version, update both values.
ARG DOTRUSH_VERSION=26.11.307
ARG DOTRUSH_SHA256=daaed53ff0d8de2bd2e7feeea845a4bfe40790800969657b8dbd6a311378e1d3
# Unity CLI version (https://public-cdn.cloud.unity3d.com/hub/prod/cli/latest.json).
ARG UNITY_CLI_VERSION=1.4.0

# ---------------------------------------------------------------------------
# 1. .NET SDK (MSBuild, Roslyn, dotnet CLI)
# ---------------------------------------------------------------------------
ENV DOTNET_ROOT=/usr/share/dotnet \
    PATH="/usr/share/dotnet:${PATH}" \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_NOLOGO=1 \
    DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1 \
    DOTNET_CLI_HOME=/config \
    NUGET_PACKAGES=/config/.nuget/packages \
    NUGET_XMLDOC_MODE=skip

# libicu + libssl are required by the .NET runtime on Ubuntu noble (the base of
# linuxserver/code-server).
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl libicu74 libssl3t64; \
    rm -rf /var/lib/apt/lists/*; \
    curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh; \
    bash /tmp/dotnet-install.sh --channel "${DOTNET_CHANNEL}" --install-dir /usr/share/dotnet --no-path; \
    ln -sf /usr/share/dotnet/dotnet /usr/bin/dotnet; \
    rm -f /tmp/dotnet-install.sh; \
    /usr/bin/dotnet --list-sdks

# ---------------------------------------------------------------------------
# 2. C# language support: DotRush from Open VSX.
#    code-server cannot use the proprietary Microsoft marketplace or C# Dev Kit.
#    DotRush is a self-contained Roslyn language server published on Open VSX.
#
#    The VSIX is downloaded and checksum-verified at build time. It is NOT
#    unpacked here: /config (which holds extensions) is a bind mount at run
#    time and would hide it. The first-run init script installs the VSIX into
#    /config/extensions with code-server itself, so the extension index is
#    created exactly the way code-server expects it. No network access is
#    needed for that step.
# ---------------------------------------------------------------------------
RUN set -eux; \
    mkdir -p /opt/code-server/extensions; \
    vsix="/opt/code-server/extensions/nromanov.dotrush-${DOTRUSH_VERSION}.vsix"; \
    curl -fsSL "https://open-vsx.org/api/nromanov/dotrush/${DOTRUSH_VERSION}/file/nromanov.dotrush-${DOTRUSH_VERSION}.vsix" -o "${vsix}"; \
    echo "${DOTRUSH_SHA256}  ${vsix}" | sha256sum -c -; \
    ls -lh "${vsix}"

# Tell the init script which DotRush version to install.
ENV DOTRUSH_VERSION=${DOTRUSH_VERSION}

# ---------------------------------------------------------------------------
# 3. Unity CLI (official `unity` command, https://unity.com/install.sh)
#    Installed Linux x64/arm64 binary into /opt/unity-cli/bin and exposed as
#    /usr/local/bin/unity so user abc and code-server terminals can run it.
#    The installer writes its shell-config bits and install receipt into a
#    throwaway HOME, and agent setup is skipped (UNITY_CLI_SKIP_SETUP=1).
#    No Unity Editor is installed in this image: `unity` commands that need a
#    project Editor/license (run, test, build, open) require one at run time;
#    version/help/release/editor discovery work as-is.
# ---------------------------------------------------------------------------
RUN set -eux; \
    tmp_home="$(mktemp -d)"; \
    curl -fsSL https://unity.com/install.sh -o /tmp/unity-install.sh; \
    HOME="${tmp_home}" \
    UNITY_CLI_HOME=/opt/unity-cli \
    UNITY_CLI_VERSION="${UNITY_CLI_VERSION}" \
    UNITY_CLI_SKIP_SETUP=1 \
    bash /tmp/unity-install.sh; \
    ln -sf /opt/unity-cli/bin/unity /usr/local/bin/unity; \
    chmod -R a+rX /opt/unity-cli; \
    HOME="${tmp_home}" /usr/local/bin/unity --version; \
    rm -rf "${tmp_home}" /tmp/unity-install.sh

# ---------------------------------------------------------------------------
# 4. Unity-aware MSBuild bridge + defaults + first-run init
# ---------------------------------------------------------------------------
# Unity-generated csproj files contain Windows paths such as
#   C:\Program Files\Unity\Hub\Editor\<version>\Editor\Data\...
#   D:\...\<project>\Library\PackageCache\...
# CustomAfterMicrosoftCommonTargets injects UnityLinuxFix.targets into every
# MSBuild evaluation so those paths are mapped to the Linux mount points.
# The Unity assemblies themselves are NOT baked into the image: at run time
# ./unity-refs (generated by scripts\sync-unity-refs.ps1) is mounted read-only
# at /opt/unity, giving /opt/unity/<version>/Editor/Data.
# UNITY_EDITOR_VERSION, UNITY_HOST_PROJECT_ROOT and UNITY_PROJECT_MOUNT are
# overridden at run time (docker-compose.yml passes the values from .env).
ENV CustomAfterMicrosoftCommonTargets=/opt/unity-linux/UnityLinuxFix.targets \
    UNITY_EDITOR_VERSION=6000.5.11f1 \
    UNITY_EDITOR_WINDOWS_BASE="C:\\Program Files\\Unity\\Hub\\Editor" \
    UNITY_EDITOR_LINUX_BASE=/opt/unity \
    UNITY_HOST_PROJECT_ROOT="D:\\personal\\unity\\temporal-defenders" \
    UNITY_PROJECT_MOUNT=/projects/temporal-defenders

COPY docker/UnityLinuxFix.targets /opt/unity-linux/UnityLinuxFix.targets
COPY docker/defaults/settings.json /opt/code-server/defaults/settings.json
COPY docker/defaults/settings.generic.json /opt/code-server/defaults/settings.generic.json
COPY docker/custom-cont-init.d/50-unity-code-server /custom-cont-init.d/50-unity-code-server
RUN chmod 755 /custom-cont-init.d/50-unity-code-server

EXPOSE 8443
