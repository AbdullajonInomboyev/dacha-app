from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path

admin.site.site_header = "DachaBor boshqaruv paneli"
admin.site.site_title = "DachaBor admin"
admin.site.index_title = "Boshqaruv"

urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/", include("dachas.urls")),
] + static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
