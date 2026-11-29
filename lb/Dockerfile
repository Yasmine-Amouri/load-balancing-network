FROM haproxy:3.0.27-alpine
USER root
RUN apk add --no-cache keepalived iproute2
COPY entrypoint.sh /entrypoint.sh
COPY keepalived.conf.template /etc/keepalived/keepalived.conf.template
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
