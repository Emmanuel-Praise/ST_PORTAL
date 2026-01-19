"""
URL configuration for catuc project.

The `urlpatterns` list routes URLs to views. For more information please see:
    https://docs.djangoproject.com/en/6.0/topics/http/urls/
Examples:
Function views
    1. Add an import:  from my_app import views
    2. Add a URL to urlpatterns:  path('', views.home, name='home')
Class-based views
    1. Add an import:  from other_app.views import Home
    2. Add a URL to urlpatterns:  path('', Home.as_view(), name='home')
Including another URLconf
    1. Import the include() function: from django.urls import include, path
    2. Add a URL to urlpatterns:  path('blog/', include('blog.urls'))
"""
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/registrar/', include('registrar.urls')),
    path('api/core/', include('core.urls')),
    path('api/auth/', include('accounts.urls')),
    path('api/messaging/', include('messaging.urls')),
    path('api/dean/', include('dean_api.urls')),
    path('api/teachers/', include('teachers.urls')),
    path('api/assignments/', include('assignments.urls')),
    path('api/resources/', include('resources.urls')), 
    path('api/attendance/', include('attendance.urls')),
    path('api/', include('exam.urls')),   # Added exam app URLs
    path('api/profiles/', include('profiles.urls')),
    path('api/studcourse/', include('studcourse.urls')),
    path('api/livestream/', include('livestream.urls')),
    path('api/course-chat/', include('course_chat.urls')), 
    path('api/studpage/', include('studpage.urls')),
    path('api/events/', include('events.urls')),
    path('api/catuc-ai/', include('catuc_ai.urls')),
    path('api/social/', include('catuc_social.urls')),
    
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)