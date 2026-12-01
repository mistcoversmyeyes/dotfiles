#!/bin/sh
set -eu

apt-get update -qq
apt-get install -y --no-install-recommends ca-certificates curl git
version=2.66.1
arch=$(dpkg --print-architecture)
case "$arch" in
    amd64) checksum=6245b50c278c1f29a4f9503f3742b7144d1263227e12bd20a4ac57de92a56d36 ;;
    arm64) checksum=ad48cae4bc2d3a658a81a6b36c28ca326acdfe456f24777cb5b3f85c2eb621c1 ;;
    *) printf 'Unsupported chezmoi architecture: %s\n' "$arch" >&2; exit 1 ;;
esac
archive="chezmoi_${version}_linux_${arch}.tar.gz"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
curl --fail --silent --show-error --location --proto '=https' --max-time 120 \
    "https://github.com/twpayne/chezmoi/releases/download/v$version/$archive" \
    -o "$scratch/$archive"
printf '%s  %s\n' "$checksum" "$scratch/$archive" | sha256sum --check --status
tar -xzf "$scratch/$archive" -C /usr/local/bin chezmoi
