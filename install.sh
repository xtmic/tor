#!/usr/bin/env bash
set -euo pipefail

# ============================================================
#  Tor autostart (snowflake) setup for Kali Linux / Debian
#  Создаёт пользовательский tor с snowflake-мостом,
#  включая его в автозапуск (systemd --user).
#  SOCKS5  : 127.0.0.1:9050
#  HTTP    : 127.0.0.1:8118  (для Chrome/Firefox, удалённый DNS)
# ============================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()  { echo -e "${GREEN}[*]${NC} $*"; }
warn()  { echo -e "${YELLOW}[!]${NC} $*"; }
die()   { echo -e "${RED}[x]${NC} $*" >&2; exit 1; }

HOME_DIR="${HOME}"
CONFIG_DIR="${HOME}/.config/tor"
DATA_DIR="${HOME}/.local/share/tor/data"
PLUGIN_DIR="${HOME}/.local/share/tor-plugins"
SERVICE_FILE="${HOME}/.config/systemd/user/tor-snowflake.service"
TORRC_FILE="${CONFIG_DIR}/torrc"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ---------- 1. зависимости ----------
info "Установка пакетов tor, obfs4proxy, snowflake-client..."
if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
    sudo apt-get update -y
    sudo apt-get install -y tor obfs4proxy snowflake-client
else
    die "Нужен sudo без пароля либо выполни вручную: apt-get install -y tor obfs4proxy snowflake-client"
fi

if [ -x /usr/bin/snowflake-client ]; then
    PLUGIN_DIR=/usr/bin
    info "Использую системные плагины из /usr/bin"
else
    # fallback: бинарники из репозитория
    mkdir -p "${PLUGIN_DIR}"
    [ -x "${SCRIPT_DIR}/bin/snowflake-client" ] || die "snowflake-client не найден (ставьте пакет либо положите bin/snowflake-client)"
    cp "${SCRIPT_DIR}/bin/snowflake-client" "${SCRIPT_DIR}/bin/obfs4proxy" "${PLUGIN_DIR}/"
    chmod +x "${PLUGIN_DIR}/"* 2>/dev/null || true
fi

# ---------- 2. конфиг ----------
info "Запись конфига ${TORRC_FILE}"
mkdir -p "${CONFIG_DIR}" "${DATA_DIR}"
sed -e "s|__HOME__|${HOME_DIR}|g" -e "s|__PLUGIN__|${PLUGIN_DIR}|g" \
    "${SCRIPT_DIR}/torrc" > "${TORRC_FILE}"

# ---------- 3. systemd user unit ----------
info "Установка юнита автозапуска"
mkdir -p "${HOME}/.config/systemd/user"
sed "s|%h|${HOME_DIR}|g" "${SCRIPT_DIR}/tor-snowflake.service" > "${SERVICE_FILE}"

systemctl --user daemon-reload
systemctl --user enable tor-snowflake.service
systemctl --user restart tor-snowflake.service

# ---------- 4. ожидание bootstrap ----------
info "Ожидание bootstrap (snowflake), до ~60 c..."
for i in $(seq 1 12); do
    if [ -f "${DATA_DIR}/tor.log" ] && grep -q 'Bootstrapped 100%' "${DATA_DIR}/tor.log"; then
        break
    fi
    sleep 5
done

if [ -f "${DATA_DIR}/tor.log" ] && grep -q 'Bootstrapped 100%' "${DATA_DIR}/tor.log"; then
    info "tor поднялся (Bootstrapped 100%)"
else
    warn "tor ещё не доbootstrapped. Смотри: tail -f ${DATA_DIR}/tor.log"
fi

# ---------- 5. автозапуск без входа в систему (опционально) ----------
if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
    sudo loginctl enable-linger "${USER}" 2>/dev/null \
        && info "Linger включён: tor будет работать и без входа в систему"
fi

cat <<EOF

${GREEN}Готово.${NC}
  SOCKS5  : 127.0.0.1:9050   (Telegram и др. с поддержкой SOCKS5)
  HTTP    : 127.0.0.1:8118   (Chrome/Firefox: HTTP-прокси, удалённый DNS)

  Управление:
    systemctl --user status  tor-snowflake
    systemctl --user restart tor-snowflake
    journalctl --user -u tor-snowflake -f
EOF
