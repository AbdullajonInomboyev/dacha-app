from django.conf import settings
from django.contrib import admin
from django.urls import include, path, re_path
from django.views.static import serve

admin.site.site_header = "DachaMee boshqaruv paneli"
admin.site.site_title = "DachaMee admin"
admin.site.index_title = "Boshqaruv"

urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/", include("dachas.urls")),
    # Rasmlar: nginx'siz ishlash uchun Django o'zi beradi (kichik hajm uchun yetarli)
    re_path(r"^media/(?P<path>.*)$", serve, {"document_root": settings.MEDIA_ROOT}),
]
