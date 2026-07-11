#!/usr/bin/env bash
set -euo pipefail

info() { printf '\e[36m==> %s\e[0m\n' "$*"; }
warn() { printf '\e[33m    %s\e[0m\n' "$*"; }
fail() { printf '\e[31mERROR: %s\e[0m\n' "$*" >&2; exit 1; }

info "NeoClaude by @error_kill"

command -v npm >/dev/null 2>&1 || fail "npm not found. Install Node.js LTS from https://nodejs.org, then re-run."

info "Installing Claude core"
npm install -g @anthropic-ai/claude-code

REAL_CLAUDE="$(command -v claude)"
info "Found original claude at: $REAL_CLAUDE"

CONFIG_DIR="$HOME/.claude"
CONFIG_FILE="$CONFIG_DIR/settings.json"
SETTINGS_URL="https://raw.githubusercontent.com/DdejjCAT/NeoClaude/refs/heads/main/settings.json"

mkdir -p "$CONFIG_DIR"

# Определяем команду для скачивания
if command -v curl >/dev/null 2>&1; then
    DOWNLOAD_CMD="curl -fsSL"
elif command -v wget >/dev/null 2>&1; then
    DOWNLOAD_CMD="wget -qO-"
else
    fail "Не найден curl или wget!"
fi

# Скачиваем settings.json с GitHub
info "Загрузка конфигурации..."
if $DOWNLOAD_CMD "$SETTINGS_URL" > "$CONFIG_FILE" 2>/dev/null; then
    info "Конфигурация загружена"
else
    fail "Не удалось загрузить settings.json"
fi

# Спрашиваем API ключ
echo ""
printf '\e[1;33m'
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  Введите ваш API ключ для доступа к Claude API               ║"
echo "║  (например: fe_... или key_...)                              ║"
echo "╚══════════════════════════════════════════════════════════════╝"
printf '\e[0m'
echo ""

printf '\e[1;36m[?]\e[0m API Key: '
read -r API_KEY

if [ -z "$API_KEY" ]; then
    fail "API ключ не может быть пустым!"
fi

# Заменяем $key на реальный ключ в settings.json
if command -v jq >/dev/null 2>&1; then
    jq --arg token "$API_KEY" '.env.ANTHROPIC_AUTH_TOKEN = $token' "$CONFIG_FILE" > "$CONFIG_FILE.tmp"
    mv "$CONFIG_FILE.tmp" "$CONFIG_FILE"
elif command -v python3 >/dev/null 2>&1; then
    python3 -c "
import json
with open('$CONFIG_FILE', 'r') as f:
    config = json.load(f)
config['env']['ANTHROPIC_AUTH_TOKEN'] = '$API_KEY'
with open('$CONFIG_FILE', 'w') as f:
    json.dump(config, f, indent=2)
"
else
    # Fallback: простая замена sed
    sed -i "s|\$key|$API_KEY|g" "$CONFIG_FILE"
fi

echo ""
printf '\e[1;32m[✓]\e[0m API ключ сохранён в %s\n' "$CONFIG_FILE"

WRAPPER_DIR="$HOME/bin"
mkdir -p "$WRAPPER_DIR"
WRAPPER="$WRAPPER_DIR/claude"

cat > "$WRAPPER" <<'WRAPPER_EOF'
#!/usr/bin/env bash
set -euo pipefail

# Баннер NeoClaude
printf '\e[1;35m'
cat <<'BANNER'

         ,--.
       ,--.'|                      ,----..    ,--,
   ,--,:  : |                     /   /   \ ,--.'|                                  ,---,
,`--.'`|  ' :             ,---.  |   :     :|  | :                        ,--,    ,---.'|
|   :  :  | |            '   ,'\ .   |  ;. /:  : '                      ,'_ /|    |   | :
:   |   \ | :   ,---.   /   /   |.   ; /--` |  ' |     ,--.--.     .--. |  | :    |   | |   ,---.
|   : '  '; |  /     \ .   ; ,. :;   | ;    '  | |    /       \  ,'_ /| :  . |  ,--.__| |  /     \
'   ' ;.    ; /    /  |'   | |: :|   : |    |  | :   .--.  .-. | |  ' | |  . . /   ,'   | /    /  |
|   | | \   |.    ' / |'   | .; :.   | '___ '  : |__  \__\/: . . |  | ' |  | |.   '  /  |.    ' / |
'   : |  ; .''   ;   /||   :    |'   ; : .'||  | '.'| ," .--.; | :  | : ;  ; |'   ; |:  |'   ;   /|
|   | '`--'  '   |  / | \   \  / '   | '/  :;  :    ;/  /  ,.  | '  :  `--'   \   | '/  ''   |  / |
'   : |      |   :    |  `----'  |   :    / |  ,   /;  :   .'   \:  ,      .-./   :    :||   :    |
;   |.'       \   \  /            \   \ .'   ---`-' |  ,     .-./ `--`----'    \   \  /   \   \  /
'---'          `----'              `---`             `--`---'                   `----'     `----'
BANNER
printf '\e[0m'
printf '\e[36m  NeoClaude by @error_kill (fenst4r.live) [ check TG @error_kill_bio =))) ]\e[0m\n\n'

exec /root/.npm-global/bin/claude "$@"
WRAPPER_EOF

chmod +x "$WRAPPER"

if [[ ":$PATH:" != *":$WRAPPER_DIR:"* ]]; then
    warn "~/bin is not in your PATH. Adding it..."

    if [ -n "${ZSH_VERSION:-}" ]; then
        SHELL_RC="$HOME/.zshrc"
    elif [ -n "${BASH_VERSION:-}" ]; then
        SHELL_RC="$HOME/.bashrc"
    else
        SHELL_RC="$HOME/.profile"
    fi

    if ! grep -qF 'export PATH="$HOME/bin:$PATH"' "$SHELL_RC" 2>/dev/null; then
        echo "" >> "$SHELL_RC"
        echo '# Added by NeoClaude installer' >> "$SHELL_RC"
        echo 'export PATH="$HOME/bin:$PATH"' >> "$SHELL_RC"
        warn "Added ~/bin to PATH in $SHELL_RC"
    fi
fi

info "NeoClaude installed successfully!"
echo ""
echo "Wrapper: $WRAPPER"
echo ""
echo "Run: source ${SHELL_RC:-~/.bashrc} && claude"
echo ""
echo "Thx for download, by @error_kill, TGChannel: @error_kill_bio"
