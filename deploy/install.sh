#!/usr/bin/env bash
# DachaBor serverini o'rnatadi/yangilaydi. Faqat o'z papkalariga yozadi:
#   /opt/dachabor (kod, venv, .env), /var/lib/dachabor (SQLite baza, rasmlar, zaxiralar),
#   systemd xizmati "dachabor" (gunicorn, 0.0.0.0:8082).
# nginx, postgresql va boshqa loyihalarga tegmaydi.
set -euo pipefail
PKG="${1:-}"; [ -n "$PKG" ] || { echo "Paket yo'li kerak"; exit 1; }
APP=/opt/dachabor
DATA=/var/lib/dachabor
PORT=8082

command -v python3 >/dev/null || { echo "python3 yo'q"; exit 1; }
python3 -c "import venv, ensurepip" 2>/dev/null || { echo "python3-venv o'rnatilmagan: apt install python3-venv"; exit 1; }
if ss -ltn "( sport = :$PORT )" | grep -q LISTEN && ! systemctl is-active --quiet dachabor; then
  echo "$PORT port boshqa dastur tomonidan band, to'xtatildi"; exit 1
fi

id dachabor >/dev/null 2>&1 || useradd --system --home $DATA --shell /usr/sbin/nologin dachabor
mkdir -p $APP $DATA/media $DATA/backups
if [ -f $DATA/db.sqlite3 ]; then
  sqlite3 $DATA/db.sqlite3 ".backup $DATA/backups/db-$(date +%Y%m%d-%H%M%S).sqlite3" 2>/dev/null \
    || cp $DATA/db.sqlite3 $DATA/backups/db-$(date +%Y%m%d-%H%M%S).sqlite3
  ls -1t $DATA/backups/db-* | tail -n +21 | xargs -r rm -f
fi

rm -rf $APP/backend.new && mkdir -p $APP/backend.new
tar -xzf "$PKG" -C $APP/backend.new
[ -d $APP/venv ] || python3 -m venv $APP/venv
$APP/venv/bin/pip install -q --upgrade pip
$APP/venv/bin/pip install -q -r $APP/backend.new/requirements.txt

if [ ! -f $APP/.env ]; then
  cat > $APP/.env <<ENV
DJANGO_SECRET_KEY=$(python3 -c 'import secrets;print(secrets.token_urlsafe(50))')
DJANGO_DEBUG=0
DJANGO_ALLOWED_HOSTS=*
SQLITE_PATH=$DATA/db.sqlite3
MEDIA_ROOT=$DATA/media
OTP_DEBUG=1
ENV
  chmod 600 $APP/.env
fi

# Yandex kaliti GitHub secret'dan kelgan bo'lsa .env ga yoziladi (fayl darhol o'chiriladi)
if [ -s /root/dachabor-yandex.key ]; then
  YK="$(tr -d '\r\n' < /root/dachabor-yandex.key)"; rm -f /root/dachabor-yandex.key
  sed -i '/^YANDEX_GEOCODER_KEY=/d' $APP/.env
  printf 'YANDEX_GEOCODER_KEY=%s\n' "$YK" >> $APP/.env
  echo "Yandex kaliti o'rnatildi"
fi

rm -rf $APP/backend.old; [ -d $APP/backend ] && mv $APP/backend $APP/backend.old
mv $APP/backend.new $APP/backend
chown -R dachabor:dachabor $DATA
cd $APP/backend
set -a; . $APP/.env; set +a
$APP/venv/bin/python manage.py migrate --noinput
$APP/venv/bin/python manage.py collectstatic --noinput -v0
$APP/venv/bin/python manage.py seed
chown -R dachabor:dachabor $DATA

cat > /etc/systemd/system/dachabor.service <<UNIT
[Unit]
Description=DachaBor API (Django + gunicorn)
After=network.target

[Service]
User=dachabor
WorkingDirectory=$APP/backend
EnvironmentFile=$APP/.env
ExecStart=$APP/venv/bin/gunicorn config.wsgi:application --bind 0.0.0.0:$PORT --workers 2 --timeout 60
Restart=always
MemoryMax=300M

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --quiet dachabor
systemctl restart dachabor
if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw status | grep -q "^$PORT/tcp" || ufw allow $PORT/tcp >/dev/null
fi
sleep 3
curl -fsS http://127.0.0.1:$PORT/api/health && echo " DachaBor ishga tushdi: port $PORT"
