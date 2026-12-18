import datetime as dt

from django.utils import timezone
from rest_framework import serializers

from .models import Amenity, Announcement, BusyRange, Dacha, DachaPhoto, Region, SiteSettings


class RegionSerializer(serializers.ModelSerializer):
    count = serializers.IntegerField(read_only=True, default=0)

    class Meta:
        model = Region
        fields = ["id", "name", "province", "center_lat", "center_lng", "count"]


class AmenitySerializer(serializers.ModelSerializer):
    class Meta:
        model = Amenity
        fields = ["id", "code", "name", "icon", "category", "is_filter"]


class PhotoSerializer(serializers.ModelSerializer):
    url = serializers.SerializerMethodField()

    class Meta:
        model = DachaPhoto
        fields = ["id", "url", "order"]

    def get_url(self, obj):
        req = self.context.get("request")
        return req.build_absolute_uri(obj.image.url) if req else obj.image.url


class BusySerializer(serializers.ModelSerializer):
    class Meta:
        model = BusyRange
        fields = ["id", "start_date", "end_date", "note"]

    def validate(self, data):
        if data["end_date"] < data["start_date"]:
            raise serializers.ValidationError("Tugash sanasi boshlanishidan oldin bo'lishi mumkin emas.")
        return data


def _period(ctx):
    today = timezone.localdate()
    return ctx.get("date_from") or today, ctx.get("date_to") or ctx.get("date_from") or today


class DachaListSerializer(serializers.ModelSerializer):
    region = serializers.CharField(source="region.name", default="")
    cover = serializers.SerializerMethodField()
    amenities = serializers.SlugRelatedField(many=True, read_only=True, slug_field="code")
    is_free = serializers.SerializerMethodField()
    busy_until = serializers.SerializerMethodField()
    is_stale = serializers.SerializerMethodField()

    class Meta:
        model = Dacha
        fields = [
            "id", "title", "region", "locality", "lat", "lng", "cover",
            "price_weekday", "price_weekend", "max_guests", "rooms", "beds", "bathrooms",
            "amenities", "is_free", "busy_until", "is_top", "is_verified",
            "availability_updated_at", "is_stale",
        ]

    def get_cover(self, obj):
        photos = list(obj.photos.all())
        if not photos:
            return None
        return PhotoSerializer(photos[0], context=self.context).data["url"]

    def get_is_free(self, obj):
        a, b = _period(self.context)
        return obj.is_free(a, b)

    def get_busy_until(self, obj):
        a, _ = _period(self.context)
        end = obj.busy_until(a)
        return end.isoformat() if end else None

    def get_is_stale(self, obj):
        days = self.context.get("stale_days") or SiteSettings.get().stale_days
        return obj.availability_updated_at < timezone.now() - dt.timedelta(days=days)


class DachaDetailSerializer(DachaListSerializer):
    photos = PhotoSerializer(many=True, read_only=True)
    amenities_full = AmenitySerializer(source="amenities", many=True, read_only=True)
    busy = serializers.SerializerMethodField()
    phone = serializers.CharField()

    class Meta(DachaListSerializer.Meta):
        fields = DachaListSerializer.Meta.fields + [
            "description", "address", "phone", "telegram", "photos", "amenities_full", "busy",
            "family_only", "alcohol_allowed", "pets_allowed", "check_in", "check_out",
        ]

    def get_busy(self, obj):
        start = timezone.localdate() - dt.timedelta(days=1)
        return BusySerializer(obj.busy_ranges_from(start), many=True).data


class OwnerDachaSerializer(serializers.ModelSerializer):
    """Egasi o'z dachasini yaratadi va tahrirlaydi."""

    amenities = serializers.SlugRelatedField(many=True, slug_field="code", queryset=Amenity.objects.all(), required=False)
    photos = PhotoSerializer(many=True, read_only=True)
    busy = BusySerializer(many=True, read_only=True)
    region = serializers.CharField(source="region.name", read_only=True, default="")

    class Meta:
        model = Dacha
        fields = [
            "id", "title", "description", "region", "locality", "address", "lat", "lng", "phone", "telegram",
            "price_weekday", "price_weekend", "max_guests", "rooms", "beds", "bathrooms", "amenities",
            "family_only", "alcohol_allowed", "pets_allowed", "check_in", "check_out",
            "status", "views", "calls", "photos", "busy", "availability_updated_at",
        ]
        read_only_fields = ["status", "views", "calls", "availability_updated_at"]

    def validate(self, data):
        if SiteSettings.get().price_required:
            price = data.get("price_weekday", getattr(self.instance, "price_weekday", None))
            if not price:
                raise serializers.ValidationError({"price_weekday": "Narxni kiriting."})
        return data


def _abs(ctx, f):
    if not f:
        return None
    req = ctx.get("request")
    return req.build_absolute_uri(f.url) if req else f.url


class SettingsSerializer(serializers.ModelSerializer):
    home_background = serializers.SerializerMethodField()
    welcome_background = serializers.SerializerMethodField()

    class Meta:
        model = SiteSettings
        fields = [
            "price_required", "min_photos", "stale_days", "support_phone", "support_telegram",
            "home_title", "home_banners", "min_app_version", "primary_color",
            "home_background", "welcome_background",
        ]

    def get_home_background(self, obj):
        return _abs(self.context, obj.home_background)

    def get_welcome_background(self, obj):
        return _abs(self.context, obj.welcome_background)


class AnnouncementSerializer(serializers.ModelSerializer):
    image = serializers.SerializerMethodField()

    class Meta:
        model = Announcement
        fields = ["id", "title", "text", "image", "button_text", "button_url", "seconds", "show_mode", "created_at"]

    def get_image(self, obj):
        return _abs(self.context, obj.image)
