# syntax=docker/dockerfile:1

# Build stage. Keep the Go version in line with go.mod.
FROM golang:1.26-alpine AS builder

WORKDIR /app

# Prebuilt swag, so it isn't compiled on every build. Same version as go.mod.
COPY --from=ghcr.io/swaggo/swag:v1.16.6 /bin/swag /usr/local/bin/swag

# Dependencies are only downloaded again when go.mod or go.sum change
COPY go.mod go.sum ./
RUN go mod download

COPY . .

# The build cache mount lets Go recompile only the packages that changed
RUN --mount=type=cache,target=/root/.cache/go-build \
    swag init -g ./main.go -o ./docs \
    && CGO_ENABLED=0 go build -trimpath -ldflags="-w -s" -o /server .

# Runtime stage: no shell or package manager. Includes CA certificates and
# timezone data, and runs as a non-root user.
FROM gcr.io/distroless/static-debian12:nonroot

WORKDIR /app

COPY --from=builder /server ./server

EXPOSE 8080

CMD ["./server"]
