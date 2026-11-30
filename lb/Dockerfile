FROM haproxy:3.0.27-alpine
USER root
RUN apk add --no-cache keepalived iproute2 tcpdump
COPY entrypoint.sh /entrypoint.sh
COPY haproxy.cfg /usr/local/etc/haproxy/haproxy.cfg
COPY keepalived.conf.template /etc/keepalived/keepalived.conf.template
RUN chmod +x /entrypoint.sh
STOPSIGNAL SIGTERM
ENTRYPOINT ["/entrypoint.sh"]
