from django.apps import AppConfig

class RegistersConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'registrar'
    
    def ready(self):
        # Import and register signals
        import registrar.signals