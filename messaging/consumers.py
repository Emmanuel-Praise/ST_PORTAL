import json
from channels.generic.websocket import AsyncWebsocketConsumer
from channels.db import database_sync_to_async
from django.utils import timezone


class ChatConsumer(AsyncWebsocketConsumer):
    async def connect(self):
        self.user = self.scope.get("user")

        if not self.user or self.user.is_anonymous:
            await self.close()
            return

        # Mark user online
        await self.set_user_online(True)

        # Join user's personal room
        self.user_room = f"user_{self.user.id}"
        await self.channel_layer.group_add(self.user_room, self.channel_name)

        self.conversation_rooms = set()
        await self.accept()

    async def disconnect(self, close_code):
        # Leave all joined rooms
        if hasattr(self, "conversation_rooms"):
            for room in list(self.conversation_rooms):
                await self.channel_layer.group_discard(room, self.channel_name)
            self.conversation_rooms.clear()

        if hasattr(self, "user_room"):
            await self.channel_layer.group_discard(self.user_room, self.channel_name)

        # Mark user offline
        await self.set_user_online(False)

    async def receive(self, text_data):
        try:
            data = json.loads(text_data)
        except json.JSONDecodeError:
            return

        action = data.get("action")

        if action == "join_conversation":
            conversation_id = data.get("conversation_id")
            if conversation_id:
                room = f"conversation_{conversation_id}"
                await self.channel_layer.group_add(room, self.channel_name)
                self.conversation_rooms.add(room)

                await self.send(text_data=json.dumps({
                    "action": "joined",
                    "conversation_id": conversation_id
                }))

        elif action == "leave_conversation":
            conversation_id = data.get("conversation_id")
            if conversation_id:
                room = f"conversation_{conversation_id}"
                if room in self.conversation_rooms:
                    await self.channel_layer.group_discard(room, self.channel_name)
                    self.conversation_rooms.discard(room)

        elif action == "send_message":
            conversation_id = data.get("conversation_id")
            message_type = data.get("type", "text")
            content = data.get("content", "")

            if conversation_id and content:
                message = await self.save_message(conversation_id, message_type, content)
                if message:
                    await self.mark_message_as_delivered(message.id)

                    await self.channel_layer.group_send(
                        f"conversation_{conversation_id}",
                        {
                            "type": "chat_message",
                            "message": {
                                "id": str(message.id),
                                "conversation_id": str(conversation_id),
                                "sender_id": self.user.id,
                                "sender_name": self.user.get_full_name() or self.user.username,
                                "type": message_type,
                                "content": content,
                                "created_at": getattr(message, "created_at", timezone.now()).isoformat(),
                            }
                        }
                    )

        elif action == "typing":
            conversation_id = data.get("conversation_id")
            if conversation_id:
                await self.channel_layer.group_send(
                    f"conversation_{conversation_id}",
                    {
                        "type": "user_typing",
                        "user_id": self.user.id,
                        "user_name": self.user.get_full_name() or self.user.username,
                    }
                )

        elif action == "read_message":
            message_id = data.get("message_id")
            conversation_id = data.get("conversation_id")

            if message_id and conversation_id:
                success = await self.mark_message_as_read(message_id)
                if success:
                    message = await self.get_message(message_id)
                    if message and getattr(message.sender, "id", None) != self.user.id:
                        await self.channel_layer.group_send(
                            f"user_{message.sender.id}",
                            {
                                "type": "message_read",
                                "message_id": message_id,
                                "conversation_id": conversation_id,
                                "read_by": self.user.id,
                                "read_by_name": self.user.get_full_name() or self.user.username,
                            }
                        )

    # ---------------- Event handlers ----------------

    async def chat_message(self, event):
        await self.send(text_data=json.dumps({
            "type": "new_message",
            "message": event["message"]
        }))

    async def user_typing(self, event):
        await self.send(text_data=json.dumps({
            "type": "user_typing",
            "user_id": event["user_id"],
            "user_name": event["user_name"],
        }))

    async def message_read(self, event):
        await self.send(text_data=json.dumps({
            "type": "message_read",
            "message_id": event["message_id"],
            "conversation_id": event["conversation_id"],
            "read_by": event["read_by"],
            "read_by_name": event["read_by_name"],
        }))

    # ---------------- Database operations ----------------

    @database_sync_to_async
    def save_message(self, conversation_id, message_type, content):
        from .models import Conversation, Participant, Message

        try:
            conversation = Conversation.objects.get(id=conversation_id)
            participant = Participant.objects.get(conversation=conversation, user=self.user)

            if getattr(participant, "is_blocked", False):
                return None

            # Handle field naming differences
            field_map = {}
            if "message_type" in [f.name for f in Message._meta.fields]:
                field_map["message_type"] = message_type
            elif "type" in [f.name for f in Message._meta.fields]:
                field_map["type"] = message_type

            message = Message.objects.create(
                conversation=conversation,
                sender=self.user,
                content=content,
                **field_map
            )

            if "updated_at" in [f.name for f in Conversation._meta.fields]:
                conversation.save(update_fields=["updated_at"])
            else:
                conversation.save()

            return message
        except (Conversation.DoesNotExist, Participant.DoesNotExist):
            return None

    @database_sync_to_async
    def mark_message_as_delivered(self, message_id):
        from .models import Message

        try:
            message = Message.objects.get(id=message_id)
            if "delivered_at" in [f.name for f in Message._meta.fields] and not getattr(message, "delivered_at", None):
                message.delivered_at = timezone.now()
                message.save(update_fields=["delivered_at"])
            else:
                message.save()
            return True
        except Message.DoesNotExist:
            return False

    @database_sync_to_async
    def mark_message_as_read(self, message_id):
        from .models import Message, MessageReadReceipt, Participant

        try:
            message = Message.objects.get(id=message_id)
            if MessageReadReceipt is not None:
                MessageReadReceipt.objects.get_or_create(message=message, user=self.user)

            participant = Participant.objects.get(conversation=message.conversation, user=self.user)
            if "last_read_at" in [f.name for f in Participant._meta.fields]:
                participant.last_read_at = timezone.now()
                participant.save(update_fields=["last_read_at"])
            else:
                participant.save()
            return True
        except (Message.DoesNotExist, Participant.DoesNotExist):
            return False

    @database_sync_to_async
    def get_message(self, message_id):
        from .models import Message
        try:
            return Message.objects.get(id=message_id)
        except Message.DoesNotExist:
            return None

    @database_sync_to_async
    def set_user_online(self, is_online):
        # Safely set fields on custom User
        updated = False
        if hasattr(self.user, "is_online"):
            self.user.is_online = is_online
            updated = True
        if hasattr(self.user, "last_seen"):
            self.user.last_seen = timezone.now()
            updated = True
        if updated:
            self.user.save()