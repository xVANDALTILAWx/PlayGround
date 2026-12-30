#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

PORT="${PORT:-3000}"
[[ "$PORT" =~ ^[0-9]+$ ]] || { echo "PORT must be numeric: $PORT" >&2; exit 1; }
BUILD_DIR="$PROJECT_DIR/public"

# This project is plain static HTML/JS: public/ is its built static output.
/usr/bin/time -p test -f "$BUILD_DIR/index.html"
/usr/bin/time -p mkdir -p /home/runner/work/_temp/omgithub-web
/usr/bin/time -p node -e 'const fs=require("node:fs"); const path=require("node:path"); const output={project:process.argv[1],directory:process.argv[2]}; fs.writeFileSync("/home/runner/work/_temp/omgithub-web/deployment-output.json", JSON.stringify(output)+"\n")' "$PROJECT_DIR" "$BUILD_DIR"

# Keep the static server in the foreground so the controller can supervise it.
/usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$BUILD_DIR"
