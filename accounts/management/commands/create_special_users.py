# create_special_users.py
from accounts.models import User
from django.core.management.base import BaseCommand

class Command(BaseCommand):
    def handle(self, *args, **options):
        # Create Registrar account
        if not User.objects.filter(username='registrar').exists():
            registrar = User.objects.create_user(
                username='Nde Frank',
                email='frank@catuc.org',
                password='registrar',  # Change this!
                first_name='Nde',
                last_name='Frank',
                role='registrar',
                status='ACTIVE',
                is_active=True
            )
            print('✅ Registrar account created')
        
        # Create Student Affairs account
        if not User.objects.filter(username='stud_affairs').exists():
            stud_affairs = User.objects.create_user(
                username='Helen Brenda',
                email='brenda@catuc.org',
                password='studaffairs',  # Change this!
                first_name='Helen',
                last_name='Brenda',
                role='stud_affairs',
                status='ACTIVE',
                is_active=True
            )
            print('✅ Student Affairs account created')