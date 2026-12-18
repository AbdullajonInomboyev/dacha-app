"""Boshlang'ich ma'lumotlar: Toshkent viloyati tumanlari va qulayliklar.

    python manage.py seed            # hududlar va qulayliklar
    python manage.py seed --demo     # + sinov uchun namuna dachalar (rasmsiz)
"""
import datetime as dt

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django.utils import timezone

from dachas.models import Amenity, BusyRange, Dacha, OwnerProfile, Region, SiteSettings

REGIONS = [
    # nomi, markaz kenglik, uzunlik (taxminiy)
    ("Bo'stonliq tumani", 41.62, 70.03),
    ("Parkent tumani", 41.29, 69.67),
    ("Qibray tumani", 41.39, 69.47),
    ("Zangiota tumani", 41.21, 69.14),
    ("Ohangaron tumani", 40.98, 69.73),
    ("Yuqori Chirchiq tumani", 41.45, 69.62),
    ("Toshkent tumani", 41.47, 69.33),
    ("Qo'rg'ontepa (Chinoz) tumani", 40.94, 68.77),
    ("Ohangaron (Angren) tog'lari", 41.02, 70.14),
    ("Toshkent shahri", 41.31, 69.28),
]

AMENITIES = [
    ("pool", "Basseyn", "pool", "main"),
    ("billiards", "Bilyard", "billiards", "fun"),
    ("tennis", "Stol tennisi", "tennis", "fun"),
    ("computer", "Kompyuter", "computer", "fun"),
    ("playstation", "PlayStation", "gamepad", "fun"),
    ("karaoke", "Karaoke", "mic", "fun"),
    ("sauna", "Sauna", "sauna", "wellness"),
    ("hammam", "Hammom", "hot_tub", "wellness"),
    ("heated_pool", "Isitiladigan basseyn", "pool", "wellness"),
    ("bbq", "Mangal", "grill", "comfort"),
    ("tapchan", "Tapchan", "deck", "comfort"),
    ("wifi", "Wi-Fi", "wifi", "comfort"),
    ("parking", "Avtoturargoh", "parking", "comfort"),
    ("winter_kitchen", "Qishki oshxona", "kitchen", "comfort"),
    ("ac", "Konditsioner", "ac", "comfort"),
    ("kids", "Bolalar maydonchasi", "kids", "comfort"),
]

DEMO = [
    ("Tog' etagidagi dacha", "Yusufxona", 41.6405, 70.0121, 3000000, 4000000, 14, 4, 10, 2, ["pool", "billiards", "tennis", "sauna", "bbq", "wifi"]),
    ("Oilaviy dacha", "Burchmulla", 41.6152, 70.1004, 1500000, 1800000, 8, 3, 6, 1, ["pool", "billiards", "bbq", "tapchan"]),
    ("Ko'l bo'yi villasi", "Chorvoq", 41.6261, 70.0315, 4000000, 6000000, 16, 5, 12, 3, ["pool", "heated_pool", "karaoke", "sauna", "computer", "parking"]),
    ("Archazor", "Sijjak", 41.6501, 70.0705, 2500000, 3000000, 12, 4, 8, 2, ["pool", "tennis", "playstation", "wifi"]),
    ("Yashil bog'", "Parkent", 41.3022, 69.6801, 2000000, 2500000, 10, 3, 7, 1, ["pool", "billiards", "bbq", "kids"]),
    ("Chimyon yo'lidagi kottej", "Qibray", 41.3951, 69.4702, 1800000, 2200000, 9, 3, 6, 2, ["pool", "computer", "ac", "winter_kitchen"]),
]


class Command(BaseCommand):
    help = "Hududlar, qulayliklar va (ixtiyoriy) namuna dachalarni qo'shadi"

    def add_arguments(self, parser):
        parser.add_argument("--demo", action="store_true")

    def handle(self, *args, **opts):
        for i, (name, lat, lng) in enumerate(REGIONS):
            Region.objects.update_or_create(name=name, defaults={"center_lat": lat, "center_lng": lng, "order": i})
        for i, (code, name, icon, cat) in enumerate(AMENITIES):
            Amenity.objects.update_or_create(code=code, defaults={"name": name, "icon": icon, "category": cat, "order": i})
        SiteSettings.get()
        self.stdout.write(self.style.SUCCESS(f"{len(REGIONS)} hudud, {len(AMENITIES)} qulaylik"))
        if not opts["demo"]:
            return
        user, _ = get_user_model().objects.get_or_create(username="+998900000000")
        owner, _ = OwnerProfile.objects.get_or_create(user=user, defaults={"phone": "+998900000000", "name": "Namuna egasi"})
        today = timezone.localdate()
        for i, (title, loc, lat, lng, p1, p2, g, rooms, beds, baths, am) in enumerate(DEMO):
            d, _ = Dacha.objects.update_or_create(
                title=title,
                owner=owner,
                defaults=dict(
                    locality=loc, lat=lat, lng=lng, phone="+998900000000", telegram="dachabor",
                    price_weekday=p1, price_weekend=p2, max_guests=g, rooms=rooms, beds=beds, bathrooms=baths,
                    status="approved", description="Namuna e'lon. Haqiqiy ma'lumotlar bilan almashtiriladi.",
                ),
            )
            d.amenities.set(Amenity.objects.filter(code__in=am))
            d.busy.all().delete()
            if i % 2:
                BusyRange.objects.create(dacha=d, start_date=today, end_date=today + dt.timedelta(days=i + 1))
            BusyRange.objects.create(dacha=d, start_date=today + dt.timedelta(days=8), end_date=today + dt.timedelta(days=10))
        self.stdout.write(self.style.SUCCESS(f"{len(DEMO)} namuna dacha"))
