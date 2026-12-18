import datetime as dt
import math

from django.conf import settings
from django.db import models
from django.utils import timezone


class Region(models.Model):
    """Tuman yoki hudud. Dachalar manziliga qarab avtomatik shu yerga guruhlanadi."""

    name = models.CharField("nomi", max_length=120, unique=True)
    province = models.CharField("viloyat", max_length=120, default="Toshkent viloyati")
    center_lat = models.FloatField("markaz kenglik", null=True, blank=True)
    center_lng = models.FloatField("markaz uzunlik", null=True, blank=True)
    order = models.PositiveIntegerField("tartib", default=100)
    is_active = models.BooleanField("ko'rinadi", default=True)

    class Meta:
        ordering = ["order", "name"]
        verbose_name = "hudud"
        verbose_name_plural = "hududlar"

    def __str__(self):
        return self.name


class Amenity(models.Model):
    CATEGORIES = [
        ("main", "Asosiy"),
        ("fun", "Ko'ngilochar"),
        ("wellness", "Sog'lomlashtirish"),
        ("comfort", "Qulaylik"),
    ]
    code = models.SlugField("kod", unique=True)
    name = models.CharField("nomi", max_length=80)
    icon = models.CharField("ikonka nomi", max_length=40, blank=True)
    category = models.CharField("turkum", max_length=20, choices=CATEGORIES, default="comfort")
    order = models.PositiveIntegerField("tartib", default=100)
    is_filter = models.BooleanField("filtrda ko'rinadi", default=True)

    class Meta:
        ordering = ["order", "name"]
        verbose_name = "qulaylik"
        verbose_name_plural = "qulayliklar"

    def __str__(self):
        return self.name


class OwnerProfile(models.Model):
    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="owner")
    phone = models.CharField("telefon", max_length=20, unique=True)
    name = models.CharField("ism", max_length=120, blank=True)
    telegram = models.CharField("telegram", max_length=64, blank=True)
    telegram_chat_id = models.BigIntegerField(null=True, blank=True)
    is_blocked = models.BooleanField("bloklangan", default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name = "dacha egasi"
        verbose_name_plural = "dacha egalari"

    def __str__(self):
        return f"{self.name or 'Egasi'} ({self.phone})"


class Dacha(models.Model):
    STATUS = [("pending", "Tekshiruvda"), ("approved", "Tasdiqlangan"), ("rejected", "Rad etilgan"), ("hidden", "Yashirilgan")]

    owner = models.ForeignKey(OwnerProfile, on_delete=models.CASCADE, related_name="dachas", verbose_name="egasi")
    title = models.CharField("nomi", max_length=120)
    description = models.TextField("tavsif", blank=True)
    region = models.ForeignKey(Region, on_delete=models.SET_NULL, null=True, blank=True, related_name="dachas", verbose_name="hudud")
    locality = models.CharField("qishloq / joy", max_length=120, blank=True)
    address = models.CharField("manzil", max_length=255, blank=True)
    lat = models.FloatField("kenglik")
    lng = models.FloatField("uzunlik")
    phone = models.CharField("telefon", max_length=20)
    telegram = models.CharField("telegram", max_length=64, blank=True)

    price_weekday = models.PositiveIntegerField("narx (ish kuni), so'm", null=True, blank=True)
    price_weekend = models.PositiveIntegerField("narx (dam olish kuni), so'm", null=True, blank=True)

    max_guests = models.PositiveSmallIntegerField("maksimal mehmonlar", default=10)
    rooms = models.PositiveSmallIntegerField("xonalar", default=1)
    beds = models.PositiveSmallIntegerField("yotoqlar soni", default=1)
    bathrooms = models.PositiveSmallIntegerField("hammomlar", default=1)
    amenities = models.ManyToManyField(Amenity, blank=True, verbose_name="qulayliklar")

    family_only = models.BooleanField("faqat oilalar uchun", default=False)
    alcohol_allowed = models.BooleanField("spirtli ichimlik mumkin", default=False)
    pets_allowed = models.BooleanField("uy hayvonlari mumkin", default=False)
    check_in = models.TimeField("kirish vaqti", default=dt.time(14, 0))
    check_out = models.TimeField("chiqish vaqti", default=dt.time(12, 0))

    status = models.CharField("holati", max_length=12, choices=STATUS, default="pending")
    is_verified = models.BooleanField("tasdiqlangan belgisi", default=False)
    is_top = models.BooleanField("TOP e'lon", default=False)
    views = models.PositiveIntegerField("ko'rishlar", default=0)
    calls = models.PositiveIntegerField("qo'ng'iroqlar", default=0)
    availability_updated_at = models.DateTimeField("bandlik yangilangan", default=timezone.now)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-is_top", "-availability_updated_at"]
        verbose_name = "dacha"
        verbose_name_plural = "dachalar"

    def __str__(self):
        return self.title

    def save(self, *args, **kwargs):
        if self.region_id is None and self.lat is not None:
            from .geo import detect_region

            self.region, locality = detect_region(self.lat, self.lng)
            if locality and not self.locality:
                self.locality = locality
        super().save(*args, **kwargs)

    # --- bandlik ---
    def busy_ranges_from(self, start):
        return [r for r in self.busy.all() if r.end_date >= start]

    def is_free(self, date_from, date_to):
        for r in self.busy.all():
            if r.start_date <= date_to and r.end_date >= date_from:
                return False
        return True

    def busy_until(self, day):
        """Kun band bo'lsa, ketma-ket band kunlarning oxirgi sanasi; bo'sh bo'lsa None."""
        ranges = sorted(self.busy.all(), key=lambda r: r.start_date)
        end = None
        cur = day
        changed = True
        while changed:
            changed = False
            for r in ranges:
                if r.start_date <= cur <= r.end_date:
                    end = r.end_date
                    cur = r.end_date + dt.timedelta(days=1)
                    changed = True
        return end

    def distance_km(self, lat, lng):
        r = 6371.0
        p1, p2 = math.radians(self.lat), math.radians(lat)
        dp, dl = p2 - p1, math.radians(lng - self.lng)
        a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
        return 2 * r * math.asin(math.sqrt(a))


class DachaPhoto(models.Model):
    dacha = models.ForeignKey(Dacha, on_delete=models.CASCADE, related_name="photos")
    image = models.ImageField("rasm", upload_to="dachas/%Y/%m/")
    order = models.PositiveSmallIntegerField("tartib", default=0)

    class Meta:
        ordering = ["order", "id"]
        verbose_name = "rasm"
        verbose_name_plural = "rasmlar"


class BusyRange(models.Model):
    dacha = models.ForeignKey(Dacha, on_delete=models.CASCADE, related_name="busy")
    start_date = models.DateField("boshlanishi")
    end_date = models.DateField("tugashi (shu kun ham band)")
    note = models.CharField("izoh", max_length=120, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["start_date"]
        verbose_name = "band kunlar"
        verbose_name_plural = "band kunlar"

    def __str__(self):
        return f"{self.start_date} - {self.end_date}"


class Report(models.Model):
    dacha = models.ForeignKey(Dacha, on_delete=models.CASCADE, related_name="reports")
    reason = models.CharField("sabab", max_length=40)
    text = models.TextField("izoh", blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    resolved = models.BooleanField("ko'rib chiqildi", default=False)

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "shikoyat"
        verbose_name_plural = "shikoyatlar"


class PhoneCode(models.Model):
    phone = models.CharField(max_length=20, db_index=True)
    code = models.CharField(max_length=6)
    attempts = models.PositiveSmallIntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)


class SiteSettings(models.Model):
    """Ilovani do'konga chiqarmasdan o'zgartirish uchun sozlamalar (bitta yozuv)."""

    price_required = models.BooleanField("narx majburiy", default=False)
    min_photos = models.PositiveSmallIntegerField("minimal rasmlar soni", default=3)
    stale_days = models.PositiveSmallIntegerField("bandlik eskirgan hisoblanadi (kun)", default=7)
    auto_approve = models.BooleanField("e'lonlar tekshiruvsiz chiqsin", default=False)
    support_phone = models.CharField("qo'llab-quvvatlash telefoni", max_length=20, blank=True)
    support_telegram = models.CharField("qo'llab-quvvatlash telegrami", max_length=64, blank=True)
    home_title = models.CharField("bosh sahifa sarlavhasi", max_length=120, default="Dam olish uchun bo'sh dacha toping")
    home_banners = models.JSONField(
        "bosh sahifa bannerlari",
        default=list,
        blank=True,
        help_text='Masalan: [{"title": "Yangi yil uchun dachalar", "subtitle": "31-dekabr", "color": "#1E5EFF", "region": 1}]',
    )
    min_app_version = models.CharField("minimal ilova versiyasi", max_length=20, default="1.0.0")
    primary_color = models.CharField("asosiy rang", max_length=7, default="#1E5EFF", help_text="Masalan #1E5EFF")
    home_background = models.ImageField("bosh sahifa fon rasmi", upload_to="site/", blank=True)
    welcome_background = models.ImageField("kirish ekrani fon rasmi", upload_to="site/", blank=True)

    class Meta:
        verbose_name = "sozlamalar"
        verbose_name_plural = "sozlamalar"

    def __str__(self):
        return "Ilova sozlamalari"

    @classmethod
    def get(cls):
        obj, _ = cls.objects.get_or_create(pk=1)
        return obj


class Announcement(models.Model):
    """Ilova ochilganda to'liq ekranda ko'rsatiladigan e'lon."""

    MODES = [("every", "Har safar ochilganda"), ("once", "Har bir telefonda bir marta"), ("daily", "Kuniga bir marta")]
    title = models.CharField("sarlavha", max_length=120, blank=True)
    text = models.TextField("matn", blank=True)
    image = models.ImageField("rasm (tik, 9:16 tavsiya)", upload_to="promo/", blank=True)
    button_text = models.CharField("tugma matni", max_length=40, blank=True, help_text="Bo'sh bo'lsa tugma chiqmaydi")
    button_url = models.CharField("tugma havolasi", max_length=255, blank=True, help_text="https://..., tel:+998..., yoki dacha:12 (dacha sahifasi)")
    seconds = models.PositiveSmallIntegerField("necha soniya ko'rinadi", default=5)
    show_mode = models.CharField("qachon ko'rsatiladi", max_length=10, choices=MODES, default="daily")
    starts_at = models.DateTimeField("boshlanishi", null=True, blank=True)
    ends_at = models.DateTimeField("tugashi", null=True, blank=True)
    is_active = models.BooleanField("yoqilgan", default=True)
    order = models.PositiveIntegerField("tartib", default=0)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["order", "-id"]
        verbose_name = "kirish e'loni"
        verbose_name_plural = "kirish e'lonlari"

    def __str__(self):
        return self.title or f"E'lon #{self.pk}"

    @classmethod
    def current(cls):
        now = timezone.now()
        return (
            cls.objects.filter(is_active=True)
            .filter(models.Q(starts_at__isnull=True) | models.Q(starts_at__lte=now))
            .filter(models.Q(ends_at__isnull=True) | models.Q(ends_at__gte=now))
            .first()
        )
