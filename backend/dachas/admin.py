from django.contrib import admin
from django.utils import timezone
from django.utils.html import format_html

from .models import Amenity, Announcement, BusyRange, Dacha, DachaPhoto, OwnerProfile, Region, Report, SiteSettings


class PhotoInline(admin.TabularInline):
    model = DachaPhoto
    extra = 1
    fields = ["preview", "image", "order"]
    readonly_fields = ["preview"]

    def preview(self, obj):
        return format_html('<img src="{}" style="height:70px;border-radius:6px">', obj.image.url) if obj.pk else ""


class BusyInline(admin.TabularInline):
    model = BusyRange
    extra = 1


@admin.register(Dacha)
class DachaAdmin(admin.ModelAdmin):
    list_display = ["title", "region", "locality", "owner", "price_weekday", "status", "is_verified", "is_top", "today", "views", "calls"]
    list_filter = ["status", "region", "is_verified", "is_top"]
    search_fields = ["title", "locality", "address", "phone", "owner__phone"]
    filter_horizontal = ["amenities"]
    inlines = [PhotoInline, BusyInline]
    actions = ["approve", "reject", "hide", "make_top", "remove_top"]
    readonly_fields = ["views", "calls", "availability_updated_at", "created_at", "map_link"]
    fieldsets = [
        (None, {"fields": ["owner", "title", "description", "status", "is_verified", "is_top"]}),
        ("Joylashuv", {"fields": ["region", "locality", "address", "lat", "lng", "map_link"]}),
        ("Aloqa va narx", {"fields": ["phone", "telegram", "price_weekday", "price_weekend"]}),
        ("Sig'imi", {"fields": ["max_guests", "rooms", "beds", "bathrooms", "amenities"]}),
        ("Qoidalar", {"fields": ["family_only", "alcohol_allowed", "pets_allowed", "check_in", "check_out"]}),
        ("Statistika", {"fields": ["views", "calls", "availability_updated_at", "created_at"]}),
    ]

    @admin.display(description="Bugun")
    def today(self, obj):
        end = obj.busy_until(timezone.localdate())
        if end:
            return format_html('<b style="color:#d92d20">{}gacha band</b>', end.strftime("%d.%m"))
        return format_html('<b style="color:#1e5eff">{}</b>', "Bo'sh")

    @admin.display(description="Xaritada")
    def map_link(self, obj):
        if obj.lat is None:
            return ""
        return format_html('<a href="https://yandex.uz/maps/?pt={},{}&z=15" target="_blank">Yandex xaritada ochish</a>', obj.lng, obj.lat)

    @admin.action(description="Tasdiqlash (ilovada chiqadi)")
    def approve(self, request, qs):
        qs.update(status="approved")

    @admin.action(description="Rad etish")
    def reject(self, request, qs):
        qs.update(status="rejected")

    @admin.action(description="Yashirish")
    def hide(self, request, qs):
        qs.update(status="hidden")

    @admin.action(description="TOP qilish")
    def make_top(self, request, qs):
        qs.update(is_top=True)

    @admin.action(description="TOP dan olish")
    def remove_top(self, request, qs):
        qs.update(is_top=False)


@admin.register(Region)
class RegionAdmin(admin.ModelAdmin):
    list_display = ["name", "province", "order", "is_active", "center_lat", "center_lng"]
    list_editable = ["order", "is_active"]


@admin.register(Amenity)
class AmenityAdmin(admin.ModelAdmin):
    list_display = ["name", "code", "category", "icon", "order", "is_filter"]
    list_editable = ["order", "is_filter"]
    prepopulated_fields = {"code": ["name"]}


@admin.register(OwnerProfile)
class OwnerAdmin(admin.ModelAdmin):
    list_display = ["phone", "name", "telegram", "is_blocked", "created_at"]
    list_filter = ["is_blocked"]
    search_fields = ["phone", "name"]


@admin.register(Report)
class ReportAdmin(admin.ModelAdmin):
    list_display = ["dacha", "reason", "created_at", "resolved"]
    list_filter = ["resolved", "reason"]
    list_editable = ["resolved"]


@admin.register(SiteSettings)
class SettingsAdmin(admin.ModelAdmin):
    fieldsets = [
        ("Ko'rinish", {"fields": ["home_title", "primary_color", "home_background", "welcome_background", "home_banners"]}),
        ("E'lonlar qoidalari", {"fields": ["price_required", "min_photos", "stale_days", "auto_approve"]}),
        ("Aloqa", {"fields": ["support_phone", "support_telegram"]}),
        ("Ilova", {"fields": ["min_app_version"]}),
    ]

    def has_add_permission(self, request):
        return not SiteSettings.objects.exists()

    def has_delete_permission(self, request, obj=None):
        return False


@admin.register(Announcement)
class AnnouncementAdmin(admin.ModelAdmin):
    list_display = ["__str__", "preview", "is_active", "show_mode", "starts_at", "ends_at", "order"]
    list_editable = ["is_active", "order"]
    fields = ["is_active", "title", "text", "image", "preview", "button_text", "button_url", "seconds", "show_mode", "starts_at", "ends_at", "order"]
    readonly_fields = ["preview"]

    @admin.display(description="Ko'rinishi")
    def preview(self, obj):
        return format_html('<img src="{}" style="height:120px;border-radius:8px">', obj.image.url) if obj.image else "-"
