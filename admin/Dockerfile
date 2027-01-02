FROM caddy:2.10-alpine
COPY Caddyfile /etc/caddy/Caddyfile
COPY *.html *.js *.css *.svg *.png *.json /srv/
COPY fonts /srv/fonts
EXPOSE 8080
