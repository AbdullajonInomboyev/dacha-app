import datetime as dt

from django.contrib.auth import get_user_model
from django.db.models import Count, F, Q
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import permissions, status, viewsets
from rest_framework.authtoken.models import Token
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.exceptions import PermissionDenied, ValidationError
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response

from . import otp
from .models import Amenity, Announcement, BusyRange, Dacha, DachaPhoto, OwnerProfile, PhoneCode, Region, Report, SiteSettings
from .serializers import (
    AmenitySerializer,
    AnnouncementSerializer,
    BusySerializer,
    DachaDetailSerializer,
    DachaListSerializer,
    OwnerDachaSerializer,
    PhotoSerializer,
    RegionSerializer,
    SettingsSerializer,
)


def _date(value, name):
    if not value:
        return None
    try:
        return dt.date.fromisoformat(value)
    except ValueError:
        raise ValidationError({name: "Sana YYYY-MM-DD ko'rinishida bo'lsin."})


@api_view(["GET"])
def health(request):
    return Response({"ok": True})


@api_view(["GET"])
def app_config(request):
    """Ilova ochilganda oladigan hamma narsa: sozlamalar, hududlar, qulayliklar."""
    regions = (
        Region.objects.filter(is_active=True)
        .annotate(count=Count("dachas", filter=Q(dachas__status="approved")))
        .order_by("order", "name")
    )
    return Response(
        {
            "settings": SettingsSerializer(SiteSettings.get(), context={"request": request}).data,
            "announcement": (lambda a: AnnouncementSerializer(a, context={"request": request}).data if a else None)(Announcement.current()),
            "regions": RegionSerializer(regions, many=True).data,
            "amenities": AmenitySerializer(Amenity.objects.all(), many=True).data,
        }
    )


class DachaViewSet(viewsets.ReadOnlyModelViewSet):
    """Ijarachilar uchun: ro'yxatdan o'tmasdan ko'rish va filtrlash.

    Filtrlar: date_from, date_to, region, guests, price_max, amenities=pool,billiards,
    free=1 (faqat bo'shlar), q (nomi bo'yicha), ids=1,2,3 (sevimlilar uchun).
    """

    def get_queryset(self):
        qs = (
            Dacha.objects.filter(status="approved", owner__is_blocked=False)
            .select_related("region")
            .prefetch_related("photos", "amenities", "busy")
        )
        p = self.request.query_params
        if p.get("region"):
            qs = qs.filter(region_id=p["region"])
        if p.get("guests"):
            qs = qs.filter(max_guests__gte=int(p["guests"]))
        if p.get("price_max"):
            qs = qs.filter(Q(price_weekday__lte=int(p["price_max"])) | Q(price_weekday__isnull=True))
        if p.get("q"):
            qs = qs.filter(Q(title__icontains=p["q"]) | Q(locality__icontains=p["q"]))
        if p.get("ids"):
            qs = qs.filter(id__in=[int(i) for i in p["ids"].split(",") if i.isdigit()])
        for code in filter(None, (p.get("amenities") or "").split(",")):
            qs = qs.filter(amenities__code=code)
        return qs.distinct()

    def get_serializer_class(self):
        return DachaDetailSerializer if self.action == "retrieve" else DachaListSerializer

    def get_serializer_context(self):
        ctx = super().get_serializer_context()
        p = self.request.query_params
        ctx["date_from"] = _date(p.get("date_from"), "date_from")
        ctx["date_to"] = _date(p.get("date_to"), "date_to")
        ctx["stale_days"] = SiteSettings.get().stale_days
        return ctx

    def list(self, request, *args, **kwargs):
        data = self.get_serializer(self.get_queryset(), many=True).data
        if request.query_params.get("free") == "1":
            data = [d for d in data if d["is_free"]]
        return Response(data)

    def retrieve(self, request, *args, **kwargs):
        obj = self.get_object()
        Dacha.objects.filter(pk=obj.pk).update(views=F("views") + 1)
        return Response(self.get_serializer(obj).data)

    @action(detail=True, methods=["post"])
    def call(self, request, pk=None):
        Dacha.objects.filter(pk=pk).update(calls=F("calls") + 1)
        return Response({"ok": True})

    @action(detail=True, methods=["post"])
    def report(self, request, pk=None):
        dacha = get_object_or_404(Dacha, pk=pk, status="approved")
        reason = (request.data.get("reason") or "").strip()[:40]
        if not reason:
            raise ValidationError({"reason": "Sababni tanlang."})
        Report.objects.create(dacha=dacha, reason=reason, text=(request.data.get("text") or "")[:1000])
        return Response({"ok": True}, status=status.HTTP_201_CREATED)


# ---------- dacha egalari ----------

@api_view(["POST"])
def request_code(request):
    phone = otp.normalize_phone(request.data.get("phone"))
    if not phone:
        raise ValidationError({"phone": "Telefon raqamini to'g'ri kiriting: +998 XX XXX XX XX"})
    recent = PhoneCode.objects.filter(phone=phone, created_at__gte=timezone.now() - dt.timedelta(hours=1)).count()
    if recent >= 5:
        return Response({"detail": "Juda ko'p urinish. Bir soatdan keyin qayta urinib ko'ring."}, status=429)
    code = otp.new_code()
    PhoneCode.objects.create(phone=phone, code=code)
    otp.send_code(phone, code)
    from django.conf import settings

    resp = {"ok": True, "phone": phone}
    if settings.OTP_DEBUG:
        resp["debug_code"] = code
    return Response(resp)


@api_view(["POST"])
def verify_code(request):
    phone = otp.normalize_phone(request.data.get("phone"))
    code = (request.data.get("code") or "").strip()
    pc = PhoneCode.objects.filter(phone=phone, created_at__gte=timezone.now() - dt.timedelta(minutes=10)).order_by("-id").first()
    if not pc:
        raise ValidationError({"code": "Kod muddati o'tgan. Yangi kod so'rang."})
    if pc.attempts >= 5:
        raise ValidationError({"code": "Urinishlar tugadi. Yangi kod so'rang."})
    if pc.code != code:
        pc.attempts += 1
        pc.save(update_fields=["attempts"])
        raise ValidationError({"code": "Kod noto'g'ri."})
    PhoneCode.objects.filter(phone=phone).delete()
    User = get_user_model()
    user, _ = User.objects.get_or_create(username=phone)
    profile, _ = OwnerProfile.objects.get_or_create(user=user, defaults={"phone": phone})
    if profile.is_blocked:
        raise PermissionDenied("Hisobingiz bloklangan.")
    token, _ = Token.objects.get_or_create(user=user)
    return Response({"token": token.key, "phone": phone, "name": profile.name})


class IsOwner(permissions.BasePermission):
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and hasattr(request.user, "owner") and not request.user.owner.is_blocked)


@api_view(["GET", "PATCH"])
@permission_classes([IsOwner])
def me(request):
    profile = request.user.owner
    if request.method == "PATCH":
        for f in ("name", "telegram"):
            if f in request.data:
                setattr(profile, f, (request.data.get(f) or "")[:120])
        profile.save()
    return Response({"phone": profile.phone, "name": profile.name, "telegram": profile.telegram})


@api_view(["DELETE"])
@permission_classes([IsOwner])
def delete_account(request):
    request.user.delete()
    return Response(status=status.HTTP_204_NO_CONTENT)


class MyDachaViewSet(viewsets.ModelViewSet):
    serializer_class = OwnerDachaSerializer
    permission_classes = [IsOwner]

    def get_queryset(self):
        return self.request.user.owner.dachas.prefetch_related("photos", "busy", "amenities").select_related("region")

    def perform_create(self, serializer):
        s = SiteSettings.get()
        serializer.save(owner=self.request.user.owner, status="approved" if s.auto_approve else "pending")

    def perform_update(self, serializer):
        obj = serializer.save()
        if obj.status == "rejected":
            obj.status = "pending"
            obj.save(update_fields=["status"])

    @action(detail=True, methods=["post"], parser_classes=[MultiPartParser, FormParser])
    def photos(self, request, pk=None):
        dacha = self.get_object()
        files = request.FILES.getlist("images") or request.FILES.getlist("image")
        if not files:
            raise ValidationError({"images": "Rasm tanlang."})
        if dacha.photos.count() + len(files) > 30:
            raise ValidationError({"images": "Ko'pi bilan 30 ta rasm."})
        start = dacha.photos.count()
        created = [DachaPhoto.objects.create(dacha=dacha, image=f, order=start + i) for i, f in enumerate(files)]
        return Response(PhotoSerializer(created, many=True, context={"request": request}).data, status=201)

    @action(detail=True, methods=["delete"], url_path=r"photos/(?P<photo_id>\d+)")
    def delete_photo(self, request, pk=None, photo_id=None):
        dacha = self.get_object()
        get_object_or_404(DachaPhoto, pk=photo_id, dacha=dacha).delete()
        return Response(status=204)

    @action(detail=True, methods=["get", "put"])
    def busy(self, request, pk=None):
        """PUT: band kunlar ro'yxatini butunlay almashtiradi. [{start_date, end_date, note}]"""
        dacha = self.get_object()
        if request.method == "PUT":
            items = request.data if isinstance(request.data, list) else request.data.get("ranges", [])
            ser = BusySerializer(data=items, many=True)
            ser.is_valid(raise_exception=True)
            dacha.busy.all().delete()
            for r in ser.validated_data:
                BusyRange.objects.create(dacha=dacha, **r)
            dacha.availability_updated_at = timezone.now()
            dacha.save(update_fields=["availability_updated_at"])
        return Response(BusySerializer(dacha.busy.all(), many=True).data)

    @action(detail=True, methods=["post"])
    def touch(self, request, pk=None):
        """'Bandlik to'g'ri' tugmasi: o'zgartirmasdan yangilangan vaqtini qo'yadi."""
        dacha = self.get_object()
        dacha.availability_updated_at = timezone.now()
        dacha.save(update_fields=["availability_updated_at"])
        return Response({"availability_updated_at": dacha.availability_updated_at})
