from django.urls import include, path
from rest_framework.routers import DefaultRouter

from . import views

router = DefaultRouter(trailing_slash=False)
router.register("dachas", views.DachaViewSet, basename="dacha")
router.register("my/dachas", views.MyDachaViewSet, basename="my-dacha")

urlpatterns = [
    path("health", views.health),
    path("config", views.app_config),
    path("auth/request-code", views.request_code),
    path("auth/verify", views.verify_code),
    path("auth/me", views.me),
    path("auth/me/delete", views.delete_account),
    path("", include(router.urls)),
]
