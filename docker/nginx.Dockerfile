FROM nginx:1.28-alpine

RUN apk add --no-cache openssl

COPY brisk/docker/nginx-entrypoint.sh /usr/local/bin/brisk-nginx-entrypoint
RUN chmod 755 /usr/local/bin/brisk-nginx-entrypoint

ENTRYPOINT ["/usr/local/bin/brisk-nginx-entrypoint"]
CMD ["nginx", "-g", "daemon off;"]
