#!/bin/bash
# Значок стриминга Discord 24/7 (версия 2: личный звонок) — установка одной командой (Ubuntu 24.04, запускать от root):
#   curl -sL https://raw.githubusercontent.com/cpok66/discord-badges/main/install.sh | bash
set -e
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a
RAW=https://raw.githubusercontent.com/cpok66/discord-badges/main

if [ "$(id -u)" != "0" ]; then echo "Запусти от root (зайди на сервер как root@...)"; exit 1; fi

echo ""
echo "=== 0. Убираю старую версию (накрутка игр, старый автопилот) ==="
systemctl disable --now fakegames fakehours stream-fix.timer stream-fix.service >/dev/null 2>&1 || true
rm -f /etc/systemd/system/fakegames.service /etc/systemd/system/fakehours.service
rm -f /usr/local/bin/fake-game /etc/fakehours.game /etc/farm.conf /run/stream-fix-viewer.last
rm -rf /opt/fakegames /root/detectable.json /root/fakegames_done.txt /root/fakegames_played.txt
pkill -f /opt/fakegames 2>/dev/null || true
systemctl daemon-reload
echo "    Готово. Входы в Discord остались, заново логиниться не нужно."

echo ""
echo "=== 1. Ставлю нужные программы (пара минут) ==="
apt-get update -qq
apt-get install -y -qq xvfb x11vnc openbox mpv wget curl dbus-x11 x11-xserver-utils xdotool wmctrl iptables >/dev/null

echo "=== 2. Ставлю Discord ==="
wget -q -O /tmp/discord.deb "https://discord.com/api/download?platform=linux&format=deb"
apt-get install -y -qq /tmp/discord.deb >/dev/null

echo "=== 3. Создаю двух пользователей и файл подкачки ==="
id streamer >/dev/null 2>&1 || useradd -m -s /bin/bash streamer
id viewer   >/dev/null 2>&1 || useradd -m -s /bin/bash viewer
if [ ! -f /swapfile ]; then
  fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile >/dev/null && swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo "=== 4. Настраиваю автозапуск ==="

# Виртуальный экран 1280x720
cat > /etc/systemd/system/xvfb.service <<'EOF'
[Unit]
Description=Virtual display :1
After=network.target

[Service]
ExecStart=/usr/bin/Xvfb :1 -screen 0 1280x720x24 -ac
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Оконный менеджер (чтобы окна нормально двигались)
cat > /etc/systemd/system/openbox.service <<'EOF'
[Unit]
Description=Openbox on :1
After=xvfb.service
Requires=xvfb.service

[Service]
Environment=DISPLAY=:1
ExecStartPre=/bin/sleep 2
ExecStart=/usr/bin/openbox
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# VNC, доступен ТОЛЬКО через SSH-туннель (снаружи не открыт)
cat > /etc/systemd/system/x11vnc.service <<'EOF'
[Unit]
Description=VNC for :1 (localhost only)
After=xvfb.service
Requires=xvfb.service

[Service]
ExecStartPre=/bin/sleep 3
ExecStart=/usr/bin/x11vnc -display :1 -localhost -forever -shared -nopw
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Видео, которое будем стримить (тестовая картинка, почти не грузит процессор)
cat > /etc/systemd/system/stream-video.service <<'EOF'
[Unit]
Description=Looping video for the stream
After=openbox.service

[Service]
User=streamer
Environment=DISPLAY=:1
ExecStartPre=/bin/sleep 4
ExecStart=/usr/bin/mpv --loop=inf --no-audio --title=STREAM av://lavfi:testsrc=size=640x360:rate=15
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# Discord основного аккаунта (стример)
cat > /etc/systemd/system/discord-streamer.service <<'EOF'
[Unit]
Description=Discord (streamer)
After=openbox.service

[Service]
User=streamer
Environment=DISPLAY=:1
ExecStartPre=/bin/sleep 6
ExecStart=/usr/bin/dbus-launch /usr/bin/discord
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Discord второго аккаунта (зритель)
cat > /etc/systemd/system/discord-viewer.service <<'EOF'
[Unit]
Description=Discord (viewer)
After=openbox.service

[Service]
User=viewer
Environment=DISPLAY=:1
ExecStartPre=/bin/sleep 10
ExecStart=/usr/bin/dbus-launch /usr/bin/discord
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

echo "=== 5. Ставлю команды stream-fix, farm-setup, farm-status, farm-update ==="
for f in stream-fix farm-setup farm-status farm-update; do
  curl -fsSL "$RAW/$f" -o "/usr/local/bin/$f"
  sed -i 's/\r$//' "/usr/local/bin/$f"
  chmod +x "/usr/local/bin/$f"
done

cat > /etc/systemd/system/stream-fix.service <<'EOF'
[Unit]
Description=Check Discord stream

[Service]
Type=oneshot
ExecStart=/usr/local/bin/stream-fix check
EOF

cat > /etc/systemd/system/stream-fix.timer <<'EOF'
[Unit]
Description=Check Discord stream every 5 minutes

[Timer]
OnBootSec=3min
OnUnitActiveSec=5min

[Install]
WantedBy=timers.target
EOF

echo "=== 6. Запускаю ==="
systemctl daemon-reload
systemctl enable --now xvfb openbox x11vnc stream-video discord-streamer discord-viewer stream-fix.timer
systemctl restart stream-video >/dev/null 2>&1

sleep 3
echo ""
farm-status
echo ""
echo "ГОТОВО! Теперь открой экран сервера через VNC и запусти: farm-setup"
