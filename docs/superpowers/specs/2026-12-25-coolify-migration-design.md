# Run the legacy site on Coolify: design

Status: approved by the owner on 2026-12-25

## Intent

`oedenberger.de` currently runs on classic web hosting (branch `main-legacy`). A Symfony 8 rewrite exists in a separate repo but does not replace the site yet. Until it does, this app (branch `main`) moves to Coolify as a Docker image, with its data and with all known security issues patched. It will replace the web hosting. It is a transitional solution, so it gets what it needs to run safely and nothing more.

## Goals

1. A database in the Coolify project "KGV Development" that holds the current live data and survives every redeployment.
2. The same data in a local database for development.
3. The app runs in Coolify as a Docker image built from this repo.
4. No open security advisories in the PHP packages; npm findings fixed or explained.
5. The files offered under `/verein/downloads` work and survive redeployments.

## Non-goals

- Domain move of `oedenberger.de`: the owner does this when everything is finished.
- Backups: the owner already covers them through Coolify and the hoster.
- Any change to `main-legacy` or the web hosting. Security updates are not ported there.
- Email. The site sends none; the contact form and registration are disabled in the code and stay disabled.
- Symfony 7 or 8, new features, redesign, removal of unused code.

## Anti-goals

- Data loss through a redeployment.
- Live data in the Git repo or in a Docker image. The repo is public and the dump contains the admin password hash.
- Visible differences from today's live site.

## Current state

- PHP 8.4, Symfony 6.4.6, Doctrine ORM 2.19, frontend built with Webpack Encore. No migrations in the repo.
- Four entities: `User`, `News`, `Executive`, `DownloadFile`. Only the admin writes data (news, executives, downloads).
- Uploaded files live in `downloads/` in the project root, outside the database and outside `public/`. The live site lists 4 of them. PHP serves them through `/verein/download/file/{id}`.
- The live database runs on MySQL 8.4.13. Rows on 2026-12-25: `news` 21, `executive` 5, `download_file` 4, `user` 2, `playground` 1 (not used by the code), `doctrine_migration_versions` 0.
- `docker-compose.yml` starts `mariadb:latest` on port 3307 with fake data from `docker/mysql/create-db-oedenberger.sql`.
- The `Dockerfile` does not parse (line 22), so every Coolify deployment fails at once. It also uses PHP 8.1 (the locked packages need 8.3 or newer) and has neither a MySQL driver nor a frontend build. There is no `.dockerignore`.
- Coolify application `hk88wsgscoc4ks4o4cs4og8w`, environment `production`: build pack `dockerfile`, branch `main`, exposed port 3000, no environment variables, domain `legacy.kgv.app.saparot.io`. Every push to `main` triggers a deployment.

## Approaches

| Approach | Trade-off |
|---|---|
| **Step by step: database, image, updates, downloads (picked by the owner)** | Each step is verified before the next, so a failure has one possible cause. Until step 3 the test domain runs today's package versions. |
| Everything in one PR | One pass, but with about 100 updated packages it is hard to tell a container, data or update problem apart. |
| Step by step, image built by GitHub Actions into a registry | Broken builds never reach Coolify, but it adds a registry and credentials. Not worth it for a transitional solution. |

## Design

### Step 1: database

- Create a Coolify MariaDB database (preconfigured type; created by the owner with image `mariadb:12.3`; the owner chose MariaDB over MySQL 8.4 as the leaner option, the data is simple enough to move) in the same project and environment as the app. Not public. Coolify gives it its own persistent volume, independent of app deployments.
- The owner exports the live database as an SQL dump (schema and data, UTF-8) and stores it outside the repo. This dump is the reference state; no changes are made on the live site afterwards without a new dump.
- Local first: replace `mariadb:latest` with `mariadb:12.3` in `docker-compose.yml` and add a named volume, so the local database survives restarts. The fake data stays as the default. A documented command loads the real dump from a path outside the repo.
- Import the same dump into Coolify only after it worked locally. If the import cannot be done through the Coolify MCP server, the owner uploads it in the Coolify UI.
- The import is a documented, repeatable overwrite, so a newer dump can replace the data at any time.
- **Done when:** the app runs locally against the imported data, `doctrine:schema:validate` shows no unexplained difference, umlauts are correct, row counts match between the dump, the local and the Coolify database, and the Coolify data is still there after a database restart.

### Step 2: Docker image

- Rewrite the `Dockerfile` after the one of the rewrite (`kgv-with-coolify`): multi-stage, pinned FrankenPHP with PHP 8.4, separate Node and Composer stages, small runtime stage, `Caddyfile` and entrypoint as files. Port 80.
- Differences from the reference: Webpack Encore instead of Tailwind/AssetMapper; `pdo_mysql` without the Postgres extensions; no migration step, because there are no migrations.
- Add a `.dockerignore` that keeps `.git`, `vendor`, `node_modules`, `.env*`, dumps and `downloads/` content out. `templates/**/*.md` must stay in the image: it is website content.
- Configuration comes from environment variables at runtime. Build-time values are dummies; no secret ends up in the image. The build creates a non-secret `.env`, because Symfony expects the file and the repo has none. `createEnvFile.php` is not used here.
- Symfony trusts the Coolify proxy, otherwise `requires_channel: https` on the admin area causes a redirect loop.
- Logs go to stderr so that Coolify shows them.
- Set in Coolify: port 80, health check, `APP_ENV=prod`, `APP_DEBUG=0`, a new `APP_SECRET`, `DATABASE_URL` with the internal host, `MAILER_DSN=null://null`, and dummy values for the `GOOGLE_RECAPTCHA_*` and `EWZ_RECAPTCHA_*` variables, which the configuration needs but the site does not use.
- Test records are removed after the checks. Until step 4, no files are uploaded or deleted in the admin area on the test domain, because they would be lost.
- **Done when:** the image builds and runs locally against the local database; the Coolify deployment is green; all public pages answer on the test domain like on the live site; admin login and creating, editing and deleting a news item work; a news item survives a redeployment.

### Step 3: security updates

- Update all Composer packages within the current constraints. A trial run gave Symfony 6.4.53 and no remaining advisories. Raise `symfony/twig-bundle` from 5.4 to 6.4 as well.
- Fix the npm findings where possible without a major upgrade. Those that remain are listed with a reason; CKEditor 4 (admin news editor only) is end of life and probably among them.
- Abandoned packages (for example `sensio/framework-extra-bundle`) stay, because they have no open advisories and replacing them does not pay off for a transitional app.
- **Done when:** `composer audit` reports no advisories, phpstan level 3 is clean, and the checks from step 2 pass again locally and in Coolify.

### Step 4: downloads

- Add a persistent Coolify volume mounted at `/app/downloads`, writable for the PHP process.
- The owner provides the content of `downloads/` from the web hosting; the files are copied into the volume. They should be copied at the same time as the dump, because the database stores the file names. Until then the download links on the test domain fail, which is accepted.
- **Done when:** all files listed on `/verein/downloads` can be downloaded, an upload in the admin area works, and both survive a redeployment.

## Constraints

- `main` is protected: every code change goes through a PR. Each merge to `main` deploys to Coolify.
- Steps 1 to 3 each get their own PR. Step 4 needs one only if code changes are necessary.
- Approval of this design covers creating the database, environment variables, port, health check and volume in the project "KGV Development". It does not cover deleting anything in Coolify or changes outside this project.
- PRs to `main` have no automatic checks, because the only workflow runs on `main-legacy`. The checks listed under "Done when" are run by hand.
- Credentials exist only in Coolify and in untracked local files.

## Left to the builder

Exact FrankenPHP and Node versions, layer layout, PHP ini values, health check path, how the page comparison with the live site is automated, and how files get into the volume.
