# BorgControl 🔲

A macOS menu bar app for controlling [OpenClaw](https://openclaw.ai) Docker services.

![Swift](https://img.shields.io/badge/Swift-5.9+-orange) ![macOS](https://img.shields.io/badge/macOS-13+-blue) ![License](https://img.shields.io/badge/license-MIT-green)

## Features

- **Menu bar Borg cube icon** — click to see service status
- **Real-time status** — checks Gateway and Signal containers every 5 seconds
- **One-click control** — ASSIMILATE (start) / SEVER LINK (stop) all services
- **Borg aesthetic** — dark theme, green glow, monospace fonts

## Prerequisites

- macOS 13+
- Docker Desktop
- An OpenClaw `docker-compose.yml` at `~/dev/openclaw/`

## Build

```bash
./build.sh
```

## Run

```bash
open build/BorgControl.app
```

## Install

```bash
cp -r build/BorgControl.app /Applications/
```

## How It Works

BorgControl manages your OpenClaw Docker Compose stack:
- **ASSIMILATE** runs `docker compose up -d`
- **SEVER LINK** runs `docker compose down`
- Status checks use `docker ps` to detect running containers

## Customization

- Replace `borg-cube.png` for a custom menu bar icon
- Avatar image is sourced from `../avatar.jpg` (your OpenClaw workspace)

## License

MIT
