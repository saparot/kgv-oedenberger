# KGV Oedenberger

## Branches and deployment

- **`main-legacy`** belongs to the legacy infrastructure (classic web hosting). Every push triggers the GitHub workflow `.github/workflows/deploy.yml`, which deploys **straight to production** via `rsync --delete`.
- **`main`** is being rebuilt and will be deployed to the new infrastructure: **Coolify**, shipped as a **Docker image**. The legacy workflow deliberately does not listen to `main`. Note: every push to `main` starts a Coolify deployment via webhook (project "KGV Development").

When merging `main` into `main-legacy`: changes made for Coolify/Docker do not belong on the legacy infrastructure.

## Working agreements

- Plan new tasks with the Superpowers skills before changing code: `superpowers:brainstorming` for requirements and design, then `superpowers:writing-plans` for the implementation plan. The plugin is enabled for this repo in `.claude/settings.json`.
- Write Markdown documentation in English. Exception: `templates/**/*.md` is website content and stays German.
