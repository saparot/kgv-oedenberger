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

## deployment

1. read https://symfony.com/doc/current/deployment.html
2. `composer install --no-dev --optimize-autoloader`
    `/usr/bin/php74 composer.phar install --no-dev --optimize-autoloader`
3. cache warm up: 
    `php bin/console cache:clear`
   `/usr/bin/php74 bin/console cache:clear`
4. install node packages: `npm ci`
5. build with encore prod asset bundle: 
`./node_modules/.bin/encore production`
