from fastapi import HTTPException, status


class AppError(HTTPException):
    """Base application HTTP error with consistent detail payload."""

    def __init__(self, status_code: int, message: str, code: str = "APP_ERROR") -> None:
        super().__init__(
            status_code=status_code,
            detail={"code": code, "message": message},
        )


class AuthError(AppError):
    def __init__(self, message: str = "Authentication required.", code: str = "AUTH_ERROR") -> None:
        super().__init__(status.HTTP_401_UNAUTHORIZED, message, code)


class ForbiddenError(AppError):
    def __init__(self, message: str = "Access denied.", code: str = "FORBIDDEN") -> None:
        super().__init__(status.HTTP_403_FORBIDDEN, message, code)


class NotFoundError(AppError):
    def __init__(self, message: str = "Resource not found.", code: str = "NOT_FOUND") -> None:
        super().__init__(status.HTTP_404_NOT_FOUND, message, code)


class ConflictError(AppError):
    def __init__(self, message: str = "Resource already exists.", code: str = "CONFLICT") -> None:
        super().__init__(status.HTTP_409_CONFLICT, message, code)


class BadRequestError(AppError):
    def __init__(self, message: str = "Invalid request.", code: str = "BAD_REQUEST") -> None:
        super().__init__(status.HTTP_400_BAD_REQUEST, message, code)
