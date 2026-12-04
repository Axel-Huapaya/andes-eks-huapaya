FROM alpine:3.22 AS build
WORKDIR /site
COPY src/ .
# Quita sangrias para publicar un HTML mas liviano
RUN sed -i 's/^[[:space:]]*//' index.html

FROM nginxinc/nginx-unprivileged:stable-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /site/ /usr/share/nginx/html/
USER 101
EXPOSE 8080
