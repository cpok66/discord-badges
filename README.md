# Значки Discord 24/7 без ПК

Сервер сам копит часы стрима и игры для значков Discord, пока ты спишь.

**Пошаговый гайд для новичков:** https://cpok66.github.io/discord-badges/

## Установка одной командой

На сервере с Ubuntu 24.04, от root:

```
curl -sL https://raw.githubusercontent.com/cpok66/discord-badges/main/install.sh | bash
```

Дальше — шаги 4–6 из гайда: войти в Discord через VNC, `farm-setup`, `fake-game start`.

## Команды

| Команда | Что делает |
| --- | --- |
| `farm-status` | показывает, всё ли работает |
| `farm-setup` | один раз запоминает, где основа и куда нажимать |
| `stream-fix` | возвращает стрим (ночью — сам, каждые 5 минут) |
| `fake-game start` | накрутка игр: 25 игр по 10 минут |
| `fake-game status` / `stop` | во что играет / остановить |

## Файлы

- `install.sh` — ставит Xvfb, Openbox, x11vnc (только localhost), mpv и два Discord как службы systemd
- `stream-fix`, `farm-setup` — автовозврат стрима через xdotool
- `fake-game` — пустые процессы с именами игр из официального списка Discord
- `farm-status` — проверка состояния

Это накрутка: правила Discord её не одобряют, значок могут обнулить, а аккаунт — заблокировать. Используешь на свой страх и риск.
