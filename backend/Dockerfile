# ══════════════════════════════════════════════════════════════
#  Stage 1 — Build: compile the Go binary
# ══════════════════════════════════════════════════════════════
FROM golang:1.22-alpine AS builder

WORKDIR /build

# Install build dependencies
RUN apk --no-cache add git ca-certificates tzdata

# Cache module downloads separately from source
COPY go.mod go.sum ./
RUN go mod download

# Copy full source and compile a fully-static binary
COPY . .
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build \
      -ldflags="-s -w -extldflags '-static'" \
      -trimpath \
      -o /agenda \
      ./cmd/server

# ══════════════════════════════════════════════════════════════
#  Stage 2 — Runtime: linuxserver baseimage-alpine
# ══════════════════════════════════════════════════════════════
FROM ghcr.io/linuxserver/baseimage-alpine:3.23-version-ee6b2f87

# ── OCI labels ───────────────────────────────────────────────
LABEL maintainer="Agenda Team" \
      org.opencontainers.image.title="Agenda Backend API" \
      org.opencontainers.image.description="Go REST API for the Agenda calendar app" \
      org.opencontainers.image.base.name="ghcr.io/linuxserver/baseimage-alpine:3.23-version-ee6b2f87"

# ── Extra runtime packages ────────────────────────────────────
RUN apk --no-cache add \
        ca-certificates \
        tzdata \
        wget \
        curl \
        npm \
        netcat-openbsd

# ── Copy compiled binary ──────────────────────────────────────
COPY --from=builder /agenda /app/agenda
RUN chmod +x /app/agenda

# ── s6-overlay service definition ────────────────────────────
# linuxserver base images use s6-overlay v3 for process supervision.
# We register the agenda binary as a longrun service so s6 starts,
# monitors, and restarts it automatically.
RUN mkdir -p \
        /etc/s6-overlay/s6-rc.d/agenda/dependencies.d \
        /etc/s6-overlay/s6-rc.d/user/contents.d

# Service type: longrun (persistent foreground process)
RUN echo "longrun" > /etc/s6-overlay/s6-rc.d/agenda/type

# Run script: executed by s6 to launch the service
RUN printf '#!/command/with-contenv sh\nexec /app/agenda\n' \
        > /etc/s6-overlay/s6-rc.d/agenda/run && \
    chmod +x /etc/s6-overlay/s6-rc.d/agenda/run

# Declare dependency on the base "base" bundle
RUN touch /etc/s6-overlay/s6-rc.d/agenda/dependencies.d/base

# Register service in the user bundle so it starts automatically
RUN touch /etc/s6-overlay/s6-rc.d/user/contents.d/agenda

# ── Application working directory ────────────────────────────
WORKDIR /app

# ── Expose API port ──────────────────────────────────────────
EXPOSE 8080

# linuxserver base image provides the s6-overlay ENTRYPOINT.
# No CMD needed — s6 reads /etc/s6-overlay/s6-rc.d/ and starts services.
