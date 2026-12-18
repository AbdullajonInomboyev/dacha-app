import datetime as dt

from django.test import TestCase
from django.utils import timezone
from rest_framework.test import APIClient

from .models import BusyRange, Dacha, Region, SiteSettings


class FlowTest(TestCase):
    def setUp(self):
        from django.core.management import call_command

        call_command("seed", "--demo", verbosity=0)
        self.c = APIClient()

    def test_config(self):
        r = self.c.get("/api/config")
        self.assertEqual(r.status_code, 200)
        self.assertTrue(r.data["regions"])
        self.assertTrue(r.data["amenities"])

    def test_list_and_filters(self):
        r = self.c.get("/api/dachas")
        self.assertEqual(r.status_code, 200)
        self.assertEqual(len(r.data), 6)
        today = timezone.localdate()
        r = self.c.get("/api/dachas", {"date_from": today.isoformat(), "free": "1"})
        self.assertTrue(all(d["is_free"] for d in r.data))
        self.assertLess(len(r.data), 6)
        r = self.c.get("/api/dachas", {"amenities": "pool,sauna"})
        self.assertTrue(all("sauna" in d["amenities"] for d in r.data))

    def test_region_autodetect(self):
        d = Dacha.objects.get(title="Yashil bog'")
        self.assertEqual(d.region.name, "Parkent tumani")
        d = Dacha.objects.get(title="Ko'l bo'yi villasi")
        self.assertEqual(d.region.name, "Bo'stonliq tumani")

    def test_busy_until_chains(self):
        d = Dacha.objects.first()
        d.busy.all().delete()
        t = timezone.localdate()
        BusyRange.objects.create(dacha=d, start_date=t, end_date=t + dt.timedelta(days=1))
        BusyRange.objects.create(dacha=d, start_date=t + dt.timedelta(days=2), end_date=t + dt.timedelta(days=4))
        self.assertEqual(d.busy_until(t), t + dt.timedelta(days=4))

    def test_owner_flow(self):
        r = self.c.post("/api/auth/request-code", {"phone": "90 123 45 67"})
        self.assertEqual(r.status_code, 200)
        code = r.data["debug_code"]
        r = self.c.post("/api/auth/verify", {"phone": "+998901234567", "code": "0000" if code != "0000" else "1111"})
        self.assertEqual(r.status_code, 400)
        r = self.c.post("/api/auth/verify", {"phone": "+998901234567", "code": code})
        self.assertEqual(r.status_code, 200)
        self.c.credentials(HTTP_AUTHORIZATION="Token " + r.data["token"])
        r = self.c.post(
            "/api/my/dachas",
            {"title": "Mening dacham", "lat": 41.63, "lng": 70.02, "phone": "+998901234567", "beds": 6, "amenities": ["pool", "billiards"]},
            format="json",
        )
        self.assertEqual(r.status_code, 201, r.data)
        did = r.data["id"]
        self.assertEqual(r.data["status"], "pending")
        self.assertEqual(r.data["region"], "Bo'stonliq tumani")
        t = timezone.localdate()
        r = self.c.put(f"/api/my/dachas/{did}/busy", [{"start_date": t.isoformat(), "end_date": (t + dt.timedelta(days=3)).isoformat()}], format="json")
        self.assertEqual(r.status_code, 200)
        self.assertEqual(len(r.data), 1)
        # tasdiqlanmagan dacha ijarachilarga ko'rinmaydi
        self.assertEqual(self.c.get(f"/api/dachas/{did}").status_code, 404)
        Dacha.objects.filter(pk=did).update(status="approved")
        r = self.c.get(f"/api/dachas/{did}")
        self.assertFalse(r.data["is_free"])
        self.assertEqual(r.data["busy_until"], (t + dt.timedelta(days=3)).isoformat())

    def test_price_required_setting(self):
        s = SiteSettings.get()
        s.price_required = True
        s.save()
        r = self.c.post("/api/auth/request-code", {"phone": "+998901112233"})
        r = self.c.post("/api/auth/verify", {"phone": "+998901112233", "code": r.data["debug_code"]})
        self.c.credentials(HTTP_AUTHORIZATION="Token " + r.data["token"])
        r = self.c.post("/api/my/dachas", {"title": "X", "lat": 41.3, "lng": 69.6, "phone": "+998901112233"}, format="json")
        self.assertEqual(r.status_code, 400)
        self.assertIn("price_weekday", r.data)


class AnnouncementTest(TestCase):
    def test_current_announcement_in_config(self):
        from .models import Announcement

        c = APIClient()
        self.assertIsNone(c.get("/api/config").data["announcement"])
        Announcement.objects.create(title="Eski", is_active=True, ends_at=timezone.now() - dt.timedelta(days=1))
        self.assertIsNone(c.get("/api/config").data["announcement"])
        Announcement.objects.create(title="Yangi yil", button_text="Ko'rish", button_url="dacha:1")
        r = c.get("/api/config").data
        self.assertEqual(r["announcement"]["title"], "Yangi yil")
        self.assertEqual(r["settings"]["primary_color"], "#1E5EFF")
        self.assertIsNone(r["settings"]["home_background"])
