FROM php:8.4-fpm-bookworm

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
        -w /var/www/html/brisk \
        -k /var/lib/brisk/ftok/brisk \
        -l /var/lib/brisk/legal \
        -y /var/lib/brisk/proxy/brisk \
        -U tcp://daemon:8090 \
        -P /brisk/ \
        -m full \
        -S nginx

WORKDIR /var/www/html/brisk/spush
