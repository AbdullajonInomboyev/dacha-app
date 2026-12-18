# DachaMee (avvalgi nomi DachaBor)

Dachalar uchun platforma: egasi dachasini e'lon qiladi va band kunlarni belgilaydi,
ijarachi ro'yxatdan o'tmasdan xaritada qaysi dacha bo'sh (ko'k) va qaysi biri band (qizil) ekanini ko'radi.

| Papka | Nima |
|---|---|
| `backend/` | Server: Django + REST API + admin panel |
| `mobile/` | Ilova: Flutter (Android, iOS, veb) |
| `deploy/` | Serverga o'rnatish: `install.sh` (port 8082, SQLite, alohida foydalanuvchi) |

## Server (backend)

```bash
cd backend
python -m venv venv && source venv/bin/activate
pip install -r requirements.txt
python manage.py migrate
python manage.py seed --demo      # hududlar, qulayliklar, 6 ta namuna dacha
python manage.py createsuperuser  # admin panel uchun
python manage.py runserver
```

- Admin panel: `/admin/`. E'lonlarni tasdiqlash, TOP qilish, shikoyatlar va **Sozlamalar**:
  narx majburiymi, minimal rasmlar soni, bosh sahifa sarlavhasi va bannerlari.
  Bular ilovani do'konga qayta chiqarmasdan o'zgaradi.
- Hudud avtomatik: dacha xaritada belgilanganda tumani aniqlanadi. `YANDEX_GEOCODER_KEY`
  berilsa, Yandex orqali (yangi tuman o'zi qo'shiladi), aks holda eng yaqin tuman markazi bo'yicha.
- SMS: `ESKIZ_EMAIL` va `ESKIZ_PASSWORD` berilmasa, kod server logiga yoziladi
  (`OTP_DEBUG=1` bo'lsa ilovaga ham qaytariladi, faqat sinov uchun).
- Testlar: `python manage.py test`

### Asosiy API

| So'rov | Nima qiladi |
|---|---|
| `GET /api/config` | sozlamalar, hududlar, qulayliklar |
| `GET /api/dachas?date_from=&date_to=&region=&guests=&price_max=&amenities=pool,sauna&free=1` | ro'yxat, har birida `is_free` va `busy_until` |
| `GET /api/dachas/{id}` | to'liq ma'lumot, rasmlar, band kunlar |
| `POST /api/auth/request-code`, `POST /api/auth/verify` | egasi telefon orqali kiradi |
| `GET/POST/PATCH /api/my/dachas` | egasining dachalari |
| `PUT /api/my/dachas/{id}/busy` | band kunlarni saqlash |
| `POST /api/my/dachas/{id}/photos` | rasm yuklash (`images`) |

## Serverga o'rnatish

`main` ga `backend/` yoki `deploy/` o'zgarganda `deploy.yml` testlarni o'tkazadi, paketni
VPS'ga yuboradi va `deploy/install.sh` ni ishga tushiradi. U faqat `/opt/dachabor`,
`/var/lib/dachabor` va `dachabor` xizmatiga yozadi (gunicorn, port 8082, SQLite baza,
har yangilanishdan oldin zaxira). Boshqa xizmatlar holati oldin/keyin solishtiriladi.

Kerakli maxfiy sozlamalar: `VPS_SSH_KEY`, `VPS_HOST`. Admin uchun serverda bir marta:
`cd /opt/dachabor/backend && set -a && . ../.env && ../venv/bin/python manage.py createsuperuser`

## Ilova (mobile)

```bash
cd mobile
flutter create --org uz.dachabor --project-name dachabor --platforms android,ios,web .
flutter run --dart-define=API_URL=http://SERVER:8082
```

GitHub Actions `main` ga har o'zgarishda APK yig'adi va **Releases** ga qo'yadi.
Server manzilini repo sozlamasida `API_URL` o'zgaruvchisi sifatida kiriting
(Settings > Secrets and variables > Actions > Variables).

## Keyingi bosqichlar
- Telegram bot: egalar bandlikni botdan belgilaydi
- Yandex xarita (hozir OpenStreetMap)
- Push xabarlar, onlayn oldindan to'lov (Click/Payme), sharhlar
- Shorebird: kichik yangilanishlarni do'konsiz yetkazish
