# Oro's public toolchain, resolved on 2026-12-01.
FROM harborio.oro.cloud/oro-platform-public/builder@sha256:1efb88b92267688d15d825b8824da2be7b1efbac6d7024488eea93800a5f90b9 AS build
USER root
WORKDIR /var/www/oro
COPY application/ .
COPY e2e/local-advisories.php tests/E2E/docker/local-advisories.php
ENV COMPOSER_ALLOW_SUPERUSER=1 COMPOSER_NO_INTERACTION=1 COMPOSER_PROCESS_TIMEOUT=1200 ORO_ENV=prod ORO_DB_VERSION=18
# An explicit local-only opt-in is required; audit reporting remains enabled.
ARG ALLOW_LOCAL_TWIG_ADVISORIES=0
ARG REFRESH_RELEASE_SYMFONY=0
RUN if [ "$ALLOW_LOCAL_TWIG_ADVISORIES" = 1 ]; then php tests/E2E/docker/local-advisories.php; fi
RUN if [ "$REFRESH_RELEASE_SYMFONY" = 1 ]; then sha256sum composer.lock | cut -d' ' -f1 > e2e-composer-lock-before.sha256 && composer update 'symfony/*' --with-all-dependencies --no-install --no-scripts --no-plugins --no-dev --no-progress; fi
RUN composer install --no-dev --prefer-dist --optimize-autoloader --no-progress
RUN composer audit --no-dev --format=json > /var/www/oro/e2e-composer-audit.json; result=$?; test "$result" -le 3 && php tests/E2E/docker/local-advisories.php --verify-audit "$ALLOW_LOCAL_TWIG_ADVISORIES"
RUN pnpm install --no-frozen-lockfile && pnpm run build

FROM harborio.oro.cloud/oro-platform-public/init@sha256:a3a0c0ee7b3396beb853ff9b920e64b5f34d4ce5e81e67b7d1f95f1420dfd7fa
ARG SOURCE_SHA
LABEL org.opencontainers.image.revision=$SOURCE_SHA
USER root
WORKDIR /var/www/oro
COPY --from=build --chown=www-data:www-data /var/www/oro /var/www/oro
COPY --chown=www-data:www-data e2e/ tests/E2E/docker/
RUN mkdir -p var/data var/cache var/logs var/sessions var/maintenance public/media && chown -R www-data:www-data var public/media && chmod +x bin/console && chmod 600 var/oauth_private.key
USER www-data
