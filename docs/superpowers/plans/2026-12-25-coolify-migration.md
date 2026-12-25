# Coolify Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Run the legacy site (branch `main`) on Coolify with its live data, a clean Docker image, patched packages and persistent downloads.

**Architecture:** A Coolify MariaDB holds the data; the app is a multi-stage FrankenPHP image that Coolify builds from the root `Dockerfile` and configures through environment variables. The steps run in order: database, image, updates, downloads.

**Tech Stack:** PHP 8.4, Symfony 6.4, Doctrine ORM 2, Webpack Encore, FrankenPHP/Caddy, MariaDB 12.3, Coolify 4.7

**Spec:** `docs/superpowers/specs/2026-12-25-coolify-migration-design.md`

## Global Constraints

- The repo is public. Never commit or bake into an image: the dump, real credentials, uploaded files. The dump lives at `~/kgv-dump/legacy.sql`, the files at `~/kgv-dump/downloads/`.
- `main` is protected: one branch and PR per step; the owner merges. Every merge deploys to Coolify.
- The live site and its database are read-only for this work. `main-legacy` is not touched.
- Coolify: only project `ogdjglpx0dn9ihg3s5nlqrig`, environment `xeqkmy3wbzaoxcjwtqlszbnj`, app `hk88wsgscoc4ks4o4cs4og8w`, database `eaeu3xcotclotlacpxvc8pni`. Nothing is deleted.
- MariaDB image `mariadb:12.3`, locally and in Coolify. Symfony stays on 6.4. Markdown documentation is in English.
- Expected rows: `news` 21, `executive` 5, `download_file` 4, `user` 2, `playground` 1, `doctrine_migration_versions` 0 (recheck against the dump).

## Review Focus

- Admin pages behind the TLS-terminating proxy: no redirect loop, secure login works (Task 4, Step 5).
- PHP 8.4 deprecations in old packages: never printed into pages, although the image has no default `php.ini` (Task 3, Step 4).
- Umlauts after the MySQL to MariaDB import: identical to the live site (Task 1, Step 5).
- `templates/**/*.md` pages (rules, costs, history): not lost through `.dockerignore` (Task 3, Step 4).
- A missing or wrong `DATABASE_URL`: the container logs a clear error to stderr, the page shows a generic error without credentials (Task 3, Step 5).

## Status and owner input

- The owner approved this plan on 2026-12-25, including these Coolify changes: environment variables, port, health check and the downloads volume. Execution: native, in one session (superpowers:executing-plans).
- The dump and the `downloads/` folder are in `~/kgv-dump/`.
- Create `feat/database` from `docs/coolify-migration-design`, so that the design and this plan are part of the first PR.
- Still needed in Task 2: the owner uploads the dump in the Coolify UI, because the MCP server cannot upload files. Not before Task 1 has passed.

---

## Step 1: database (branch `feat/database`)

### Task 1: Local MariaDB with the live data

**Files:**
- Modify: `docker-compose.yml`
- Create: `bin/import-dump.sh`, `bin/db-counts.sql`
- Modify: `README.md` (section "Database")

**Interfaces:**
- Produces: service `kgvdb` on port 3307, database `kgvdb`, user `developer`; `bin/import-dump.sh <dump.sql>`; `bin/db-counts.sql`, which prints one `table, rows` line per table.

- [ ] **Step 1:** In `docker-compose.yml`, pin `mariadb:12.3`, add the named volume `kgvdb-data:/var/lib/mysql`, and drop the obsolete `version` key and the `--default-authentication-plugin` option (check first that no client needs it). The fake data stays as the init script.
- [ ] **Step 2:** Write `bin/db-counts.sql`: exact `COUNT(*)` for the six tables listed under Global Constraints.
- [ ] **Step 3:** Write `bin/import-dump.sh <dump.sql>`. It fails with a message if the argument is missing, the file does not exist, or the file lies inside the repo. It drops and recreates only the local `kgvdb` database, imports with `utf8mb4`, stops on the first SQL error, and prints the counts.
- [ ] **Step 4:** Check the guards: no argument, a missing file and a file inside the repo each exit non-zero and leave the counts unchanged.
- [ ] **Step 5:** Run `bin/import-dump.sh ~/kgv-dump/legacy.sql` twice. Expected: the same counts both times, equal to the rows in the dump. Start the app with PHP 8.4 against it: `/news`, `/verein/vorstand` and `/impressum` show the same text as the live site, including umlauts.
- [ ] **Step 6:** Run `php bin/console doctrine:schema:validate`. Record every difference in the PR; the unused `playground` table is expected. Do not change the schema.
- [ ] **Step 7:** Run `docker compose down && docker compose up -d`. Expected: counts unchanged.
- [ ] **Step 8:** Document start, import and the "never commit a dump" rule in `README.md`. Commit, push, open the PR.

### Task 2: Coolify database

**Interfaces:**
- Consumes: the running database `eaeu3xcotclotlacpxvc8pni`, created by the owner (image `mariadb:12.3`, database `default`, user `mariadb`, not public, volume at `/var/lib/mysql`).
- Produces: the imported data and `DATABASE_URL` on the app.

- [ ] **Step 1:** Confirm that the database still matches the description above and is `running:healthy`.
- [ ] **Step 2:** Confirm that it is empty (no tables in `default`) before anything is imported.
- [ ] **Step 3:** The owner imports `legacy.sql` in the Coolify UI (database, import backup) and runs `bin/db-counts.sql` in the database terminal. Expected: the same counts as in Task 1.
- [ ] **Step 4:** Restart the database and count again. Expected: unchanged.
- [ ] **Step 5:** Set `DATABASE_URL` on the app: internal host, `serverVersion=<version the server reports>-MariaDB`, `charset=utf8mb4`, runtime only.

---

## Step 2: Docker image (branch `feat/docker-image`)

### Task 3: Image that runs locally

**Files:**
- Rewrite: `Dockerfile`
- Create: `.dockerignore`, `Caddyfile`, `docker/php/zz-app.ini`, `bin/smoke.sh`
- Modify: `config/packages/framework.yaml`, `config/packages/prod/monolog.yaml`, `config/packages/prod/deprecations.yaml`, `docker-compose.yml`

**Interfaces:**
- Consumes: service `kgvdb` from Task 1.
- Produces: an image listening on port 80; `bin/smoke.sh <base-url>`, exit 0 only if every check passes; environment variable `TRUSTED_PROXIES`.

- [ ] **Step 1:** Write `bin/smoke.sh <base-url>`. It requests every public GET route without parameters (list them with `debug:router`; `/register` redirects) and compares status and `<title>` with `https://www.oedenberger.de`. It fails on any difference and on the strings `Deprecated:`, `Warning:` or `Fatal error:` in a body. Run it against a server that is not running. Expected: non-zero.
- [ ] **Step 2:** Write the `Dockerfile` after `../kgv-symfony8/kgv-with-coolify/Dockerfile`:
  - base: pinned `dunglas/frankenphp` 1.x with PHP 8.4; extensions `pdo_mysql`, `intl`, `zip`, `opcache`
  - node stage: `npm ci`, then `encore production`; only `public/build` is copied on
  - build stage: `composer install --no-dev` from the lock file, a generated `.env` with dummy values, cache warmup and `assets:install` with `APP_ENV=prod`
  - runtime stage: port 80, `var/` and `downloads/` writable for the PHP user, no Composer or Node
- [ ] **Step 3:** Supporting files:
  - `Caddyfile`: as in the reference (`auto_https off`, `:80`, root `/app/public`, `php_server`)
  - `zz-app.ini`: `display_errors=Off`, `log_errors=On`, `memory_limit=256M`, `upload_max_filesize=15M`, `post_max_size=16M`
  - `.dockerignore`: `.git`, `.github`, `.idea`, `.claude`, `docs`, `tests`, `vendor`, `node_modules`, `var`, `public/build`, `public/bundles`, `.env*`, `*.sql`, `downloads/*`, `resources`. No pattern may match `templates/**/*.md`.
  - `framework.yaml`: `trusted_proxies: '%env(TRUSTED_PROXIES)%'` with the default `127.0.0.1`, and the `x-forwarded-for`, `-host`, `-proto`, `-port` headers
  - production logs and deprecations go to `php://stderr`
  - `docker-compose.yml`: service `app` in the profile `prod`, built from the `Dockerfile`, port 8080 to 80, connected to `kgvdb`
- [ ] **Step 4:** Build, start, and run `bin/smoke.sh http://localhost:8080`. Expected: exit 0. Then confirm that `/verein/satzung` contains the text of `templates/club/rules/rules.md`.
- [ ] **Step 5:** Start the image with a wrong database password. Expected: `/news` answers 500 with the generic error page, no credentials in the body, the cause in `docker logs`.
- [ ] **Step 6:** Search the image for leaks: no `.git`, no `*.sql`, no uploaded files, and only dummy values in `.env` and `docker history`.
- [ ] **Step 7:** Run phpstan (`analyse src --level 3 --memory-limit=1G`). Expected: no errors. Commit, push, open the PR.

### Task 4: Image on Coolify

**Interfaces:**
- Consumes: `DATABASE_URL` from Task 2, the image from Task 3.

- [ ] **Step 1:** Set the runtime variables: `APP_ENV=prod`, `APP_DEBUG=0`, a new random `APP_SECRET`, `TRUSTED_PROXIES=127.0.0.1,REMOTE_ADDR`, `MAILER_DSN=null://null`, and dummies for the `GOOGLE_RECAPTCHA_*` and `EWZ_RECAPTCHA_*` keys.
- [ ] **Step 2:** Set exposed port 80 and an HTTP health check on `/datenschutz` (needs no database, so a database outage does not take the container down).
- [ ] **Step 3:** The owner merges the PR. Expected: deployment `finished`, app `running:healthy`.
- [ ] **Step 4:** Run `bin/smoke.sh https://legacy.kgv.app.saparot.io`. Expected: exit 0.
- [ ] **Step 5:** `/administration/news/` redirects once to the login over HTTPS, without a loop. The owner logs in, creates and edits a test news item; it appears on `/news`.
- [ ] **Step 6:** Redeploy. Expected: the test item is still there. The owner deletes it; the `news` count matches the dump again.

---

## Step 3: security updates (branch `fix/security-updates`)

### Task 5: Update packages

**Files:**
- Modify: `composer.json`, `composer.lock`, `package.json`, `package-lock.json`, plus code only where an update requires it

- [ ] **Step 1:** Record the starting point: `composer audit --locked` and `npm audit`.
- [ ] **Step 2:** Raise `symfony/twig-bundle` to `6.4.*` and run `composer update`. Expected: `composer audit --locked` finds no advisories, and `composer validate --strict` passes. Commit.
- [ ] **Step 3:** Run `npm audit fix` without `--force`, then `encore production`. List what remains, with the reason, in the PR. Commit.
- [ ] **Step 4:** Run phpstan, `lint:container` and `lint:twig templates`, then rebuild the image and run `bin/smoke.sh` locally. Expected: all pass.
- [ ] **Step 5:** Locally, test the admin area in a browser: log in, create, edit and delete news with the CKEditor toolbar, edit an executive.
- [ ] **Step 6:** Open the PR. After the merge, repeat Task 4, Steps 3 to 6.

---

## Step 4: downloads

### Task 6: Persistent downloads

- [ ] **Step 1:** The files in `~/kgv-dump/downloads/` were downloaded through the website, so they carry the public names (contents verified identical to the live site on 2026-12-25). Copy them to `~/kgv-dump/downloads-server/` under the names in `download_file.file_name`, otherwise the app does not find them:

  | id | downloaded as | name on the server |
  |---|---|---|
  | 9 | `anschrift-nderungsformular.pdf` | `63ccd78381413_2021_Wohnungsaenderung.pdf` |
  | 10 | `genehmigungsantrag-solaranlage.pdf` | `63ccd8252f0e5_2022_Antrag_Genehmigung_Solaranlage.pdf` |
  | 13 | `merkblatt-f-r-p-chter-des-stadtverbandes.pdf` | `63ccda1572b8d_2022_Merkblatt_neu.pdf` |
  | 14 | `antrag-laubenversicherung.pdf` | `694a4f0c748b0_Antrag Laubenversicherung.pdf` |

- [ ] **Step 2:** Mount `~/kgv-dump/downloads-server/` locally at `/app/downloads`. Expected: all 4 links on `/verein/downloads` answer 200, and the files match the originals by checksum.
- [ ] **Step 3:** Create a persistent volume at `/app/downloads` (`manage_storage`, type `persistent`) and redeploy.
- [ ] **Step 4:** Copy the files into the volume, readable and writable for the PHP user. The MCP server cannot upload files, so the owner runs the prepared command on the server.
- [ ] **Step 5:** On the test domain: all 4 downloads match by checksum. The owner uploads a test file. After a redeployment, all 5 still work. The owner deletes the test file.
- [ ] **Step 6:** Update `CLAUDE.md` and `README.md` to the new deployment. Open the PR.
