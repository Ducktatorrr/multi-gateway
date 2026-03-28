# syntax=docker/dockerfile:1

FROM rust:1-alpine AS builder

RUN apk add --no-cache build-base protobuf

WORKDIR /build
COPY . .

# Alpine targets native musl on both amd64 and arm64, avoiding cross-compilation.
# --target overrides the x86_64 default in .cargo/config.toml.
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/build/target \
    RUST_TARGET=$(rustc -vV | sed -n 's/^host: //p') && \
    cargo build --release --target "$RUST_TARGET" && \
    cp "target/$RUST_TARGET/release/helium-multi-gateway" /helium-multi-gateway

FROM gcr.io/distroless/static-debian12

COPY --from=builder /helium-multi-gateway /usr/local/bin/helium-multi-gateway
COPY docker/settings.toml /etc/helium-multi-gateway/settings.toml

VOLUME ["/data/keys"]
EXPOSE 1680/udp
EXPOSE 4468/tcp

ENTRYPOINT ["/usr/local/bin/helium-multi-gateway"]
CMD ["--config", "/etc/helium-multi-gateway/settings.toml", "run"]
