FROM php:8.4-fpm-bookworm

ARG BRISK_PLAYERS_N=5
ARG BRISK_CARD_HAND=8

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        git \
        libfreetype6-dev \
        libjpeg62-turbo-dev \
        libonig-dev \
        libpng-dev \
        libpq-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" gd mbstring pcntl pgsql shmop sysvsem sysvshm \
    && rm -rf /var/lib/apt/lists/*

COPY brisk/ /opt/brisk/
COPY brisk-img/ /opt/brisk-img/

RUN mkdir -p \
        /var/www/html/Etc \
        /var/lib/brisk/ftok/brisk \
        /var/lib/brisk/legal \
        /var/lib/brisk/proxy/brisk \
    && cd /opt/brisk \
    && ./INSTALL.sh \
        -n "${BRISK_PLAYERS_N}" \
        -c "${BRISK_CARD_HAND}" \
        -w /var/www/html/brisk \
        -k /var/lib/brisk/ftok/brisk \
        -l /var/lib/brisk/legal \
        -y /var/lib/brisk/proxy/brisk \
        -U tcp://daemon:8090 \
        -P /brisk/ \
        -m full \
        -S nginx

RUN pecl install xdebug \
    && docker-php-ext-enable xdebug \
    && printf '\nenv[XDEBUG_MODE] = $XDEBUG_MODE\nenv[XDEBUG_CONFIG] = $XDEBUG_CONFIG\nenv[PHP_IDE_CONFIG] = $PHP_IDE_CONFIG\n' \
        >> /usr/local/etc/php-fpm.d/www.conf

COPY brisk/docker/xdebug.ini /usr/local/etc/php/conf.d/zz-xdebug.ini

WORKDIR /var/www/html/brisk/spush
