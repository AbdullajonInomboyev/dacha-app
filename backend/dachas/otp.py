"""Telefon raqamini bir martalik kod bilan tasdiqlash (dacha egalari uchun)."""
import json
import logging
import random
import re
import urllib.parse
import urllib.request

from django.conf import settings

log = logging.getLogger(__name__)


def normalize_phone(raw):
    digits = re.sub(r"\D", "", raw or "")
    if len(digits) == 9:
        digits = "998" + digits
    if not re.fullmatch(r"998\d{9}", digits):
        return None
    return "+" + digits


def new_code():
    return f"{random.SystemRandom().randint(0, 9999):04d}"


def _eskiz_token():
    data = urllib.parse.urlencode({"email": settings.ESKIZ_EMAIL, "password": settings.ESKIZ_PASSWORD}).encode()
    with urllib.request.urlopen("https://notify.eskiz.uz/api/auth/login", data=data, timeout=8) as r:
        return json.load(r)["data"]["token"]


def send_code(phone, code):
    text = f"DachaMee: tasdiqlash kodi {code}"
    if settings.ESKIZ_EMAIL and settings.ESKIZ_PASSWORD:
        try:
            token = _eskiz_token()
            body = urllib.parse.urlencode({"mobile_phone": phone.lstrip("+"), "message": text, "from": "4546"}).encode()
            req = urllib.request.Request("https://notify.eskiz.uz/api/message/sms/send", data=body)
            req.add_header("Authorization", f"Bearer {token}")
            urllib.request.urlopen(req, timeout=8).read()
            return True
        except Exception as e:
            log.warning("SMS yuborilmadi: %s", e)
            return False
    log.info("SMS xizmati sozlanmagan. %s uchun kod: %s", phone, code)
    return True
