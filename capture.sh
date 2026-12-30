#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CAPTURE_URL="${CAPTURE_URL:?CAPTURE_URL is required}"
CAPTURE_DIR="${CAPTURE_DIR:?CAPTURE_DIR is required}"
mkdir -p "$CAPTURE_DIR"

# Browser navigation/infrastructure failures are retryable; a loaded but broken
# project (missing visible content or runtime errors) is a permanent defect.
if ! command -v playwright-cli >/dev/null 2>&1; then
  echo "playwright-cli is unavailable" >&2
  exit 75
fi

browser_open=false
close_browser() {
  if [[ "$browser_open" == true ]]; then
    /usr/bin/time -p playwright-cli close >/dev/null 2>&1 || true
    browser_open=false
  fi
}
trap close_browser EXIT

if ! /usr/bin/time -p playwright-cli open "$CAPTURE_URL"; then
  echo "Browser could not navigate to $CAPTURE_URL" >&2
  exit 75
fi
browser_open=true
/usr/bin/time -p sleep 2

# Ensure the page has rendered visible content and did not report script errors.
if ! /usr/bin/time -p playwright-cli eval "(() => { const body=document.body; const text=(body?.innerText||'').trim(); const canvas=document.querySelector('canvas'); const visible=!!(body && (text.length>0 || (canvas && canvas.getBoundingClientRect().width>0 && canvas.getBoundingClientRect().height>0))); if(!visible) throw new Error('No rendered page content'); if(window.__captureErrors && window.__captureErrors.length) throw new Error(window.__captureErrors.join('; ')); return visible; })()"; then
  echo "Page loaded but rendered content validation failed" >&2
  exit 1
fi
/usr/bin/time -p playwright-cli screenshot --filename="$CAPTURE_DIR/final-desktop.png"
/usr/bin/time -p playwright-cli resize 390 844
/usr/bin/time -p sleep 1
if ! /usr/bin/time -p playwright-cli eval "(() => { const body=document.body; const text=(body?.innerText||'').trim(); const canvas=document.querySelector('canvas'); return !!(body && (text.length>0 || (canvas && canvas.getBoundingClientRect().width>0))); })()"; then
  echo "Mobile page rendering validation failed" >&2
  exit 1
fi
/usr/bin/time -p playwright-cli screenshot --filename="$CAPTURE_DIR/final-mobile.png"
close_browser
