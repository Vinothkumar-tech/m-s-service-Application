# pyrefly: ignore [missing-import]
from rest_framework_simplejwt.authentication import JWTAuthentication
# pyrefly: ignore [missing-import]
from rest_framework_simplejwt.exceptions import InvalidToken, AuthenticationFailed
# pyrefly: ignore [missing-import]
from .models import UserLogin

class UserLoginJWTAuthentication(JWTAuthentication):
    """
    Custom JWT Authentication backend that resolves tokens against MySQL User_Login table
    instead of the default Django auth_user table.
    """
    def get_user(self, validated_token):
        try:
            user_id = validated_token.get('user_id')
        except KeyError:
            raise InvalidToken('Token contained no recognizable user identification')

        if not user_id:
            raise InvalidToken('Token contained no recognizable user identification')

        try:
            user = UserLogin.objects.get(user_id=user_id)
        except UserLogin.DoesNotExist:
            raise AuthenticationFailed('User not found', code='user_not_found')

        if not user.is_active:
            raise AuthenticationFailed('User is inactive', code='user_inactive')

        return user


def validate_strong_password(password: str) -> tuple[bool, str]:
    """
    Validates that a password satisfies strong password criteria:
    - Minimum 8 characters
    - At least 1 uppercase letter (A-Z)
    - At least 1 lowercase letter (a-z)
    - At least 1 numeric digit (0-9)
    - At least 1 special character (!@#$%^&*()_+-=[]{};':"|,.<>/?~`)
    """
    import re
    if not password or len(password) < 8:
        return False, "Password must be at least 8 characters long."
    if not re.search(r'[A-Z]', password):
        return False, "Password must contain at least one uppercase letter (A-Z)."
    if not re.search(r'[a-z]', password):
        return False, "Password must contain at least one lowercase letter (a-z)."
    if not re.search(r'[0-9]', password):
        return False, "Password must contain at least one numeric digit (0-9)."
    if not re.search(r'[!@#$%^&*()_+\-=\[\]{};\':"\\|,.<>\/?~`]', password):
        return False, "Password must contain at least one special character (!@#$%^&* etc.)."
    return True, ""
