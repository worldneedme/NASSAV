# Stage 1: Go Builder (both m3u8 downloader and backend server)
FROM golang:1.22-alpine AS builder

WORKDIR /build

RUN apk add --no-cache git build-base

# Build m3u8-Downloader-Go
RUN git clone https://github.com/Greyh4t/m3u8-Downloader-Go.git src && \
    cd src && git checkout tags/v1.5.2 && \
    go build -o /build/m3u8-Downloader-Go

# Build Backend
COPY backend /build/backend
WORKDIR /build/backend
RUN go mod tidy
RUN CGO_ENABLED=1 go build -o /build/nassav-server .

# Stage 2: Final Image
FROM python:3.11-alpine

WORKDIR /app

# Install FFmpeg and runtime dependencies
RUN apk add --no-cache ffmpeg

# Copy application source first
COPY . .

# Copy compiled binaries (overwrite if exists)
COPY --from=builder /build/m3u8-Downloader-Go tools/m3u8-Downloader-Go
COPY --from=builder /build/nassav-server /app/nassav-server

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Ensure tools are executable
RUN chmod +x tools/m3u8-Downloader-Go /app/nassav-server

# Create necessary directories
RUN mkdir -p logs db cfg

# Expose backend port
EXPOSE 31471

# Entrypoint
ENTRYPOINT ["/app/nassav-server"]
