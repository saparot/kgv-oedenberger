# KGV Oedenberger

## Branches and deployment

- **`main`** is **production**: https://www.oedenberger.de runs on **Coolify** as a **Docker image** built from the root `Dockerfile`. Every push to `main` starts a deployment via webhook (project "KGV Development", app also at https://legacy.kgv.app.saparot.io).
- On Coolify, configuration comes from environment variables. The MariaDB database and the uploaded files (volume at `/app/downloads`) survive deployments, everything else in the container does not.
- The repo is public: never commit dumps, credentials or uploaded files.
- **`main-legacy`** belongs to the old web hosting, which no longer serves the domain since 2026-12-25 and is kept as a fallback. Every push triggers `.github/workflows/deploy.yml`, which deploys there via `rsync --delete`.

When merging `main` into `main-legacy`: changes made for Coolify/Docker do not belong on the legacy infrastructure.

## Working agreements

- Plan new tasks with the Superpowers skills before changing code: `superpowers:brainstorming` for requirements and design, then `superpowers:writing-plans` for the implementation plan. The plugin is enabled for this repo in `.claude/settings.json`.
- Write Markdown documentation in English. Exception: `templates/**/*.md` is website content and stays German.
