# catuc_ai/management/commands/cleanup_conversations.py
from django.core.management.base import BaseCommand
from catuc_ai.models import AIConversation


class Command(BaseCommand):
    help = 'Delete AI conversations older than 10 days'

    def handle(self, *args, **options):
        count = AIConversation.delete_expired_conversations()
        self.stdout.write(
            self.style.SUCCESS(f'Successfully deleted {count} expired conversations')
        )