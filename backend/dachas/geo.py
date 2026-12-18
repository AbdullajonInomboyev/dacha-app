"""Koordinatadan hududni (tumanni) aniqlash.

Yandex Geocoder kaliti berilgan bo'lsa, tuman va joy nomi o'shandan olinadi va
yangi tuman avtomatik qo'shiladi. Kalit bo'lmasa, eng yaqin hudud markazi tanlanadi.
"""
import json
import logging
import math
import urllib.parse
import urllib.request

from django.conf import settings

log = logging.getLogger(__name__)


def _dist(lat1, lng1, lat2, lng2):
    dx = (lng2 - lng1) * math.cos(math.radians((lat1 + lat2) / 2))
    return math.hypot(lat2 - lat1, dx)


def _yandex(lat, lng):
    q = urllib.parse.urlencode(
        {"apikey": settings.YANDEX_GEOCODER_KEY, "geocode": f"{lng},{lat}", "format": "json", "lang": "uz_UZ", "results": 5}
    )
    with urllib.request.urlopen(f"https://geocode-maps.yandex.ru/1.x/?{q}", timeout=5) as r:
        data = json.load(r)
    district = locality = province = None
    for m in data["response"]["GeoObjectCollection"]["featureMember"]:
        for c in m["GeoObject"]["metaDataProperty"]["GeocoderMetaData"]["Address"]["Components"]:
            if c["kind"] == "area" and "tuman" in c["name"].lower() and not district:
                district = c["name"]
            elif c["kind"] == "province" and not province:
                province = c["name"]
            elif c["kind"] == "locality" and not locality:
                locality = c["name"]
    return district, locality, province


def detect_region(lat, lng):
    from .models import Region

    if settings.YANDEX_GEOCODER_KEY:
        try:
            district, locality, province = _yandex(lat, lng)
            if district:
                region, created = Region.objects.get_or_create(
                    name=district, defaults={"province": province or "", "center_lat": lat, "center_lng": lng}
                )
                return region, locality or ""
        except Exception as e:  # tarmoq xatosi dacha saqlanishiga to'sqinlik qilmasin
            log.warning("Yandex geocoder xatosi: %s", e)
    regions = [r for r in Region.objects.filter(center_lat__isnull=False)]
    if not regions:
        return None, ""
    best = min(regions, key=lambda r: _dist(lat, lng, r.center_lat, r.center_lng))
    return best, ""
