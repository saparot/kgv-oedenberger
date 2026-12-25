# kgv-oedenberger

website for kleingarten Verein Oedenberger Strasse, Nuernberg. 

## development
1. npm install
2. composer install
3. start symfony webserver `symfony server:start`
4. start npm with webpack: `npm run watch`  

## Database

The local database is MariaDB 12.3 in Docker, on port 3307 (database `kgvdb`, user `developer`):

```
docker compose up -d
```

If port 3307 is taken, choose another one with `KGVDB_PORT=3317 docker compose up -d` and use it in `DATABASE_URL`.

The first start creates fake data. The data is kept in the volume `kgvdb-data` and survives `docker compose down`.

To work with real data, import an SQL dump. This **replaces** the local database and can be repeated with a newer dump at any time:

```
bin/import-dump.sh ~/kgv-dump/legacy.sql
```

The script prints the row counts at the end. `bin/db-counts.sql` contains the same query, to compare with another database.

**Never commit a dump.** This repo is public and a dump contains password hashes and personal data. Keep it outside the repo; the script refuses files inside it.

## Deployment

### Coolify (branch `main`)

Every push to `main` builds the `Dockerfile` and deploys the image to https://www.oedenberger.de (also reachable at https://legacy.kgv.app.saparot.io).

- The container listens on port 80. Health check: `/datenschutz`, which needs no database.
- These environment variables are set in Coolify, for runtime only: `APP_ENV`, `APP_DEBUG`, `APP_SECRET`, `DATABASE_URL`, `TRUSTED_PROXIES`, `MAILER_DSN`, `GOOGLE_RECAPTCHA_*` and `EWZ_RECAPTCHA_*`. The image contains only dummy values.
- Uploaded files are kept in a persistent volume at `/app/downloads`. It must be writable for `www-data`. The file names must match `download_file.file_name` in the database.
- Logs go to stderr and appear in Coolify.

Run the same image locally on http://localhost:8080:

```
docker compose --profile prod up -d --build
```

### Old web hosting (branch `main-legacy`)

No longer serves the domain since 2026-12-25, kept as a fallback. The GitHub workflow `.github/workflows/deploy.yml` still deploys every push to it. Manual steps:

1. read https://symfony.com/doc/current/deployment.html
2. `composer install --no-dev --optimize-autoloader`
    `/usr/bin/php74 composer.phar install --no-dev --optimize-autoloader`
3. cache warm up: 
    `php bin/console cache:clear`
   `/usr/bin/php74 bin/console cache:clear`
4. install node packages: `npm ci`
5. build with encore prod asset bundle: 
`./node_modules/.bin/encore production`
