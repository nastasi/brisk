proxy_pass              http://brisk_daemon;
proxy_http_version      1.1;
proxy_buffering         off;
proxy_request_buffering off;
proxy_read_timeout      3600s;
proxy_send_timeout      3600s;
gzip                    off;

proxy_set_header Host              $host;
proxy_set_header X-Real-Ip         $remote_addr;
proxy_set_header X-Forwarded-Proto $scheme;
proxy_set_header Upgrade           $http_upgrade;
proxy_set_header Connection        $connection_upgrade;

error_page 502 503 504 /brisk/daemon-down.html;
