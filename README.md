## Vamidicreations Apps - Unofficial UmbrelOS App Store

Add this repository in umbrelOS under:

`App Store -> Community app stores`

Store URL:

`https://github.com/vamidi/Vamidicreations-Umbrel-Store`

## Store Identity

| Field | Value |
|-------|-------|
| Store id | `vamidicreations` |
| Apps | `vamidicreations-excalidash-mcp`, `vamidicreations-unity-code-server` |
| Published ports | `vamidicreations-excalidash-mcp` -> `9003`, `vamidicreations-unity-code-server` -> `8443` |

Per Umbrel community store rules, each app folder name must match its
`umbrel-app.yml` `id`, and each `id` must start with the store id (`vamidicreations-`).
Folders without an `umbrel-app.yml` (`excalidash-mcp-build/`, `unity-code-server/`)
are source/build folders and are ignored by Umbrel.

## Install Prerequisites

- `vamidicreations-excalidash-mcp`: `ghcr.io/vamidi/excalidash-mcp` and `nginx:alpine` must be
  anonymously pullable by the Umbrel host. ExcaliDash 0.6.0 or later is required for the API key
  endpoints, and the API key needs the `Read drawings` and `Write drawings` scopes.
- `vamidicreations-unity-code-server`: `ghcr.io/vamidi/unity-code-server` must be anonymously
  pullable by the Umbrel host. A Unity Editor licence is only needed if you use the Unity CLI to
  create/open Unity projects inside the container.

## Packaging

| App folder | Manifest + compose | Image built from |
|------------|--------------------|------------------|
| `vamidicreations-excalidash-mcp/` | Umbrel app package (nginx auth/status sidecar + `server`) | `excalidash-mcp-build/` by `.github/workflows/release.yaml` (`ghcr.io/vamidi/excalidash-mcp:sha-07b8720`) |
| `vamidicreations-unity-code-server/` | Umbrel app package (`server` only, `/config` + `/projects` volumes) | `unity-code-server/` by `.github/workflows/release.yaml` (`ghcr.io/vamidi/unity-code-server:sha-4d12e13`) |

## CI

`.github/workflows/release.yaml` is the single **Release** workflow for both
projects:

- **Automatic:** on pushes to `master` and pull requests, a `changes` job detects
  which project changed with `dorny/paths-filter` — `vamidicreations-excalidash-mcp/**` +
  `excalidash-mcp-build/**` for `excalidash-mcp`, `unity-code-server/**` +
  `vamidicreations-unity-code-server/**` for `unity-code-server`, and the workflow file
  itself for both. Test jobs run for the
  affected project(s); on non-PR runs the multi-arch image is built and pushed to
  `ghcr.io/<owner>/<project>`. Tag pushes (`v*`) build both projects.
- **Manual:** **Actions → Release → Run workflow** and pick the `project` input —
  `all`, `unity-code-server` or `excalidash-mcp`.
- Pull requests run the test jobs only (no image push).

## Device Testing

Follow `docs/UMBREL_DEVICE_TESTING.md`. Record real-device outcomes in the table
below after testing.

## Tested On umbrelOS

| Date | Environment | umbrelOS version | Apps verified | Notes |
|------|-------------|------------------|---------------|-------|
| 2026-04-02 | Physical Umbrel on LAN (`umbrel.local`) | 1.5 | Store listing: Hermes Gateway, OpenCode | Community store listing verified on-device. Restart, reinstall, and persistence were not exercised in that pass. |
| 2026-04-03 | Workstation packaging and CI | - | `harmalh-opencode` synced to v0.2.1 and `harmalh-worldmonitor` synced to digest-pinned GHCR images | Native Umbrel installs were not re-run in that pass. Refresh the community store on-device and follow the device-testing checklist before relying on those builds. |

## Official Umbrel App Store

Official submissions still go through `getumbrel/umbrel-apps`. See
`docs/OFFICIAL_SUBMISSION.md`.

This repository is a template to create an Umbrel Community App Store. These additional app stores allow developers to distribute applications without submitting to the [Official Umbrel App Store](https://github.com/getumbrel/umbrel-apps).

## How to use:

1. Start by clicking the "Use this template" button located above.
2. Assign an ID and name to your app store within the `umbrel-app-store.yml` file. This file specifies two important attributes:
   - `id` - Acts as a unique prefix for every app within your Community App Store. You must start your application's ID with your app store's ID. For instance, in this template, the app store ID is `sparkles`, and there's an app named `hello world`. Consequently, the app's ID should be: `excalidash-mcp`.
   - `name` - This is the name of the Community App Store displayed in the umbrelOS UI.
3. Change the name of the `excalidash-mcp` folder to match your app's ID. The app ID is for you to decide. For example, if your app store ID is `whistles`, and your app is named My Video Downloader, you could set its app ID to `whistles-my-video-downloader`, and rename the folder accordingly.
4. Next, enter your app's listing details in the `whistles-my-video-downloader/umbrel-app.yml`. These are displayed in the umbrelOS UI.
5. Include the necessary Docker services in `whistles-my-video-downloader/docker-compose.yml`.
6. That's it! Your Community App Store, featuring your unique app, is now set up and ready to go. To use your Community App Store, you can add its GitHub url the umbrelOS user interface as shown in the following demo:


https://user-images.githubusercontent.com/10330103/197889452-e5cd7e96-3233-4a09-b475-94b754adc7a3.mp4