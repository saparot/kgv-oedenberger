# syntax=docker/dockerfile:1

# 1) FrankenPHP with the extensions the app needs
FROM dunglas/frankenphp:1.14.3-php8.4-trixie AS php_base
WORKDIR /app
RUN install-php-extensions pdo_mysql intl zip opcache

# 2) Frontend: only public/build is copied on
FROM node:24-alpine AS node_build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY webpack.config.js ./
COPY assets ./assets
RUN npx encore production

# 3) Composer packages and Symfony cache
FROM php_base AS build
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1
COPY composer.json composer.lock symfony.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --no-interaction --no-progress
COPY . .
COPY --from=node_build /app/public/build ./public/build
# Symfony expects a .env file. These are dummies, the real values are environment variables of the container.
RUN cat > .env <<'EOF'
APP_ENV=prod
APP_DEBUG=0
APP_SECRET=dummy
DATABASE_URL="mysql://dummy:dummy@127.0.0.1:3306/dummy?serverVersion=12.3.4-MariaDB&charset=utf8mb4"
MAILER_DSN=null://null
GOOGLE_RECAPTCHA_SITE_KEY=dummy
GOOGLE_RECAPTCHA_SECRET=dummy
EWZ_RECAPTCHA_SITE_KEY=dummy
EWZ_RECAPTCHA_SECRET=dummy
CONTACT_FORM_TO=dummy@example.org
CONTACT_FORM_FROM=dummy@example.org
EOF
RUN composer dump-autoload --no-dev --classmap-authoritative --no-interaction \
 && php bin/console cache:clear \
 && php bin/console assets:install public \
 # without dummies for these two, a missing variable is an error that names it \
 && sed -i '/^APP_SECRET=/d; /^DATABASE_URL=/d' .env

# 4) Runtime: no Composer, no Node, not root
FROM php_base AS runtime
COPY docker/php/zz-app.ini /usr/local/etc/php/conf.d/zz-app.ini
COPY Caddyfile /etc/frankenphp/Caddyfile
COPY --from=build /app /app
RUN mkdir -p var/log downloads \
 && chown -R www-data:www-data var downloads /data /config
USER www-data
EXPOSE 80
CMD ["frankenphp", "run", "--config", "/etc/frankenphp/Caddyfile"]
