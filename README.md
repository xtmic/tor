# Tor autostart (snowflake) для Kali / Debian

Автозапуск пользовательского tor на `127.0.0.1:9050` с snowflake-мостом
(обход блокировок: работает там, где torproject.org заблокирован, — брокер
snowflake доступен отдельным доменом).

- SOCKS5: `127.0.0.1:9050` — Telegram и любые приложения с поддержкой SOCKS5
- HTTP:   `127.0.0.1:8118` — Chrome/Firefox (HTTP-прокси tor, удалённый DNS)
- Запускается через `systemd --user` при входе в систему (с `loginctl
  enable-linger` — ещё и без входа)

## Установка

```bash
git clone https://github.com/xtmic/tor
cd tor
chmod +x install.sh
./install.sh
```

Скрипт:
1. ставит `tor`, `obfs4proxy`, `snowflake-client` (apt, нужен sudo);
2. пишет `~/.config/tor/torrc` (снежный мост);
3. ставит юнит `~/.config/systemd/user/tor-snowflake.service` и включает его;
4. ждёт bootstrap до 100% и печатает статус.

## Настройка браузера

Chrome / Chromium / Firefox: прокси `HTTP 127.0.0.1:8118` (не путать с SOCKS —
на 9050 работает только SOCKS5, HTTP-CONNECT туда даёт `ERR_TUNNEL_CONNECTION_FAILED`).

Проверка IP через Tor: http://2ip.io/ (обход сайты вроде ifconfig.me часто
режут tor-выходы).

## Управление

```bash
systemctl --user status  tor-snowflake
systemctl --user restart tor-snowflake
journalctl --user -u tor-snowflake -f
tail -f ~/.local/share/tor/data/tor.log
```

## Файлы

| Файл | Назначение |
|------|-----------|
| `install.sh` | установщик |
| `torrc` | конфиг tor (шаблон, подставляет `$HOME`) |
| `tor-snowflake.service` | юнит автозапуска |

Проверено: Kali Linux Rolling 2026.2, tor 0.4.9.x.
