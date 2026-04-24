#!/usr/bin/env bash
# rocky-speak-ru installer
# Creates ~/.rocky_say/, sets up a Python 3.11 venv with all TTS deps,
# downloads Rocky's reference audio, and symlinks `rocky_ru` into ~/.local/bin.
#
# Usage:
#   ./install.sh              # full install with TTS
#   ./install.sh --no-tts     # transformer only, no XTTS model
#
set -euo pipefail

TTS_ENABLED=1
for arg in "$@"; do
    case "$arg" in
        --no-tts) TTS_ENABLED=0 ;;
        -h|--help)
            sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
    esac
done

ROCKY_DIR="$HOME/.rocky_say"
VENV_DIR="$ROCKY_DIR/venv"
REFERENCE_WAV="$ROCKY_DIR/rocky_training_audio_scrubbed.wav"
REFERENCE_URL="https://pedramamini.com/dropbox/rocky_training_audio_scrubbed.wav"
BIN_DIR="$HOME/.local/bin"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROCKY_RU="$SCRIPT_DIR/rocky_ru"

if [ ! -f "$ROCKY_RU" ]; then
    echo "ERROR: rocky_ru not found next to install.sh" >&2
    exit 1
fi

echo "==> rocky-speak-ru installer"
echo "    ROCKY_DIR = $ROCKY_DIR"
echo "    TTS       = $([ $TTS_ENABLED -eq 1 ] && echo 'yes' || echo 'no')"

if ! command -v python3.11 >/dev/null 2>&1; then
    echo "ERROR: python3.11 not found." >&2
    echo "  macOS:  brew install python@3.11" >&2
    echo "  Debian/Ubuntu: sudo apt install python3.11 python3.11-venv" >&2
    exit 1
fi

if [ $TTS_ENABLED -eq 1 ] && ! command -v ffmpeg >/dev/null 2>&1; then
    echo "ERROR: ffmpeg not found." >&2
    echo "  macOS:  brew install ffmpeg" >&2
    echo "  Debian/Ubuntu: sudo apt install ffmpeg" >&2
    exit 1
fi

mkdir -p "$ROCKY_DIR" "$BIN_DIR"

if [ ! -x "$VENV_DIR/bin/python3" ]; then
    echo "==> Creating Python 3.11 venv at $VENV_DIR"
    python3.11 -m venv "$VENV_DIR"
    "$VENV_DIR/bin/pip" install --quiet --upgrade pip
else
    echo "==> venv already exists at $VENV_DIR"
fi

if [ $TTS_ENABLED -eq 1 ]; then
    echo "==> Installing full dependencies (this may take several minutes and ~1.7 GB)"
    "$VENV_DIR/bin/pip" install \
        'torch==2.5.1' 'torchaudio==2.5.1' \
        'transformers==4.44.0' \
        coqui-tts \
        pymorphy3 pymorphy3-dicts-ru
else
    echo "==> Installing transformer-only dependencies"
    "$VENV_DIR/bin/pip" install pymorphy3 pymorphy3-dicts-ru
fi

if [ $TTS_ENABLED -eq 1 ]; then
    if [ ! -f "$REFERENCE_WAV" ]; then
        echo "==> Downloading Rocky reference audio (~22 MB)"
        curl -L -o "$REFERENCE_WAV" "$REFERENCE_URL"
    else
        echo "==> Reference audio already present at $REFERENCE_WAV"
    fi
fi

install -m 0755 "$ROCKY_RU" "$ROCKY_DIR/rocky_ru"

WRAPPER="$BIN_DIR/rocky_ru"
cat > "$WRAPPER" <<'EOF'
#!/bin/sh
exec "$HOME/.rocky_say/venv/bin/python3" "$HOME/.rocky_say/rocky_ru" "$@"
EOF
chmod +x "$WRAPPER"

echo ""
echo "==> Installed."
echo "    rocky_ru -> $WRAPPER -> $ROCKY_DIR/rocky_ru"
echo ""
if ! echo "$PATH" | tr ':' '\n' | grep -qx "$BIN_DIR"; then
    echo "WARNING: $BIN_DIR is not in your PATH."
    echo "Add this to your shell rc:"
    echo '    export PATH="$HOME/.local/bin:$PATH"'
    echo ""
fi

echo "Try it:"
if [ $TTS_ENABLED -eq 1 ]; then
    echo '    rocky_ru "Привет, как у тебя дела?"'
    echo ""
    echo "Note: the first TTS run downloads ~1.9 GB XTTS v2 model,"
    echo "      so the first call takes about 5 minutes."
else
    echo '    rocky_ru --transform-only "Привет, как у тебя дела?"'
fi
