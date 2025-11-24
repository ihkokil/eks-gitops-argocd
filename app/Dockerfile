# Build Stage
FROM golang:1.22-alpine AS builder

WORKDIR /app

# Copy Go module files (if present) or source
COPY src/ /app/src/

# Compile binary statically
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -ldflags="-w -s" -o /app/server ./src/main.go

# Create non-root user details
RUN echo "appuser:x:1000:1000:App User:/:/sbin/nologin" > /etc/passwd-app

# Final Minimal Scratch Stage
FROM scratch

ARG VERSION=1.0.0
ARG BUILD_DATE

LABEL org.opencontainers.image.title="myapp" \
      org.opencontainers.image.description="Go HTTP server for EKS GitOps with ArgoCD" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.created="${BUILD_DATE}"

# Copy passwd for non-root user
COPY --from=builder /etc/passwd-app /etc/passwd
COPY --from=builder /app/server /server

USER 1000:1000
EXPOSE 8080

ENTRYPOINT ["/server"]
