FROM node:22-alpine@sha256:83d923b3c7447fd998cbada9d918d67f64efc7375a104f4ce681f0e8cd496400 AS web
WORKDIR /src/web
COPY web/package*.json ./
RUN npm ci
COPY web/ ./
RUN npm run build

FROM golang:1.26.12-alpine@sha256:4d2cf55d41880773be5cf6ad35fbdd53d3555d44e476a7892594482eac973bbe AS server
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY cmd/ ./cmd/
COPY internal/ ./internal/
RUN CGO_ENABLED=0 GOWORK=off go build -trimpath -ldflags="-s -w" -o /odee ./cmd/odee

FROM alpine:3.23@sha256:469c9ea410b9215eaee7976ba6c0639039b444be8e5d638f7abbada189971eb2
# The upgrade takes the security fixes released after the base image was built.
RUN apk upgrade --no-cache \
    && apk add --no-cache ca-certificates tzdata poppler-utils tesseract-ocr \
      tesseract-ocr-data-eng tesseract-ocr-data-nld tesseract-ocr-data-fra \
    && addgroup -g 10001 odee \
    && adduser -D -u 10001 -G odee odee \
    && mkdir -p /app/web/dist \
    && chown odee:odee /app
WORKDIR /app
COPY --from=server /odee /usr/local/bin/odee
COPY --from=web /src/web/dist /app/web/dist
USER 10001:10001
ENV ODEE_ADDR=:8098 ODEE_WEB_DIR=/app/web/dist ODEE_AUTH_MODE=github ODEE_DEV_MODE=false ODEE_DEMO=false
EXPOSE 8098
ENTRYPOINT ["/usr/local/bin/odee"]
