# KGV Oedenberger

## Branches and deployment

- **`main-legacy`** belongs to the legacy infrastructure (classic web hosting). Every push triggers the GitHub workflow `.github/workflows/deploy.yml`, which deploys **straight to production** via `rsync --delete`.
- **`main`** is deployed to the new infrastructure: **Coolify**, shipped as a **Docker image** built from the root `Dockerfile`. The legacy workflow deliberately does not listen to `main`. Note: every push to `main` starts a Coolify deployment via webhook (project "KGV Development", app at https://legacy.kgv.app.saparot.io).
- On Coolify, configuration comes from environment variables. The MariaDB database and the uploaded files (volume at `/app/downloads`) survive deployments, everything else in the container does not.
- After a deployment, run `bin/smoke.sh https://legacy.kgv.app.saparot.io`. It compares all public pages with the live site.
- The repo is public: never commit dumps, credentials or uploaded files.

When merging `main` into `main-legacy`: changes made for Coolify/Docker do not belong on the legacy infrastructure.

## Working agreements

- Plan new tasks with the Superpowers skills before changing code: `superpowers:brainstorming` for requirements and design, then `superpowers:writing-plans` for the implementation plan. The plugin is enabled for this repo in `.claude/settings.json`.
- Write Markdown documentation in English. Exception: `templates/**/*.md` is website content and stays German.
