FROM golang:1.23 AS build
RUN go install github.com/rakyll/hey@v0.1.4
COPY rxload.go /src/rxload.go
RUN CGO_ENABLED=0 go build -o /go/bin/rxload /src/rxload.go

FROM debian:12-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl iperf3 iproute2 procps \
 && rm -rf /var/lib/apt/lists/*
COPY --from=build /go/bin/hey /usr/local/bin/hey
COPY --from=build /go/bin/rxload /usr/local/bin/rxload
COPY sonde.sh /usr/local/bin/sonde.sh
RUN chmod +x /usr/local/bin/sonde.sh
CMD ["sleep", "infinity"]
