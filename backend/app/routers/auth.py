from fastapi import APIRouter, Depends, HTTPException, Request, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.db import get_db
from app.mail import Mailer, get_mailer
from app.models import User
from app.recovery import (
    NEUTRAL_RESET_MESSAGE,
    EmailInUse,
    MailUnavailable,
    RateLimited,
    RecoveryRejected,
    confirm_email,
    issue_registration_verification,
    request_email_verification,
    request_password_reset,
    reset_password,
)
from app.schemas import (
    EmailConfirmRequest,
    EmailRequest,
    DeleteAccountRequest,
    LoginRequest,
    MessageResponse,
    PasswordResetConfirmRequest,
    PasswordResetRequest,
    RegisterRequest,
    TokenResponse,
    UserOut,
)
from app.security import create_access_token, get_current_user, hash_password, verify_password

router = APIRouter(prefix="/auth", tags=["auth"])
me_router = APIRouter(tags=["auth"])


def _client_host(request: Request) -> str:
    if request.client is None or not request.client.host:
        return "unknown"
    return request.client.host


def _token_response(user: User) -> TokenResponse:
    return TokenResponse(
        access_token=create_access_token(user.id, user.token_version),
        username=user.username,
        email=user.email,
        email_verified=user.email_verified,
    )


@router.post("/register", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
def register(
    body: RegisterRequest,
    db: Session = Depends(get_db),
    mailer: Mailer = Depends(get_mailer),
) -> TokenResponse:
    user = User(
        username=body.username,
        password_hash=hash_password(body.password),
        email=body.email,
        email_verified=False,
        token_version=0,
    )
    db.add(user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        if body.email is not None and db.scalar(select(User.id).where(User.email == body.email)):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="That email can't be used.",
            ) from None
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Username already taken",
        ) from None
    db.refresh(user)
    issue_registration_verification(db, mailer, user)
    db.refresh(user)
    return _token_response(user)


@router.delete("/account", status_code=status.HTTP_204_NO_CONTENT)
def delete_account(
    body: DeleteAccountRequest,
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Response:
    if not verify_password(body.password, current.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect password.",
        )
    db.delete(current)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/login", response_model=TokenResponse)
def login(body: LoginRequest, db: Session = Depends(get_db)) -> TokenResponse:
    user = db.scalar(select(User).where(User.username == body.username.strip()))
    if user is None or not verify_password(body.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid username or password",
        )
    return _token_response(user)


@router.post("/forgot-password", response_model=MessageResponse, status_code=status.HTTP_202_ACCEPTED)
def forgot_password(
    body: PasswordResetRequest,
    request: Request,
    db: Session = Depends(get_db),
    mailer: Mailer = Depends(get_mailer),
) -> MessageResponse:
    request_password_reset(db, mailer, body.email, _client_host(request))
    return MessageResponse(message=NEUTRAL_RESET_MESSAGE)


@router.post("/reset-password", response_model=MessageResponse)
def reset_password_route(
    body: PasswordResetConfirmRequest,
    request: Request,
    db: Session = Depends(get_db),
) -> MessageResponse:
    try:
        reset_password(db, body.email, body.code, body.password, _client_host(request))
    except RecoveryRejected as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=exc.message,
        ) from None
    return MessageResponse(message="Password updated. Sign in with your new password.")


@router.post("/email/request", response_model=MessageResponse)
def request_email(
    body: EmailRequest,
    request: Request,
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    mailer: Mailer = Depends(get_mailer),
) -> MessageResponse:
    return _send_verification(body, request, current, db, mailer)


@router.post("/recovery-email", response_model=MessageResponse)
def add_recovery_email(
    body: EmailRequest,
    request: Request,
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    mailer: Mailer = Depends(get_mailer),
) -> MessageResponse:
    return _send_verification(body, request, current, db, mailer)


@router.post("/email/confirm", response_model=UserOut)
def confirm_email_route(
    body: EmailConfirmRequest,
    request: Request,
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> User:
    try:
        confirm_email(db, current, body.email, body.code, _client_host(request))
    except EmailInUse as exc:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=exc.message) from None
    except RateLimited as exc:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail=exc.message,
        ) from None
    except RecoveryRejected as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=exc.message) from None
    db.refresh(current)
    return current


@me_router.get("/me", response_model=UserOut)
def me(current: User = Depends(get_current_user)) -> User:
    return current


def _send_verification(
    body: EmailRequest,
    request: Request,
    current: User,
    db: Session,
    mailer: Mailer,
) -> MessageResponse:
    try:
        message = request_email_verification(
            db, mailer, current, body.email, _client_host(request)
        )
    except EmailInUse as exc:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=exc.message) from None
    except RateLimited as exc:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail=exc.message,
        ) from None
    except MailUnavailable as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=exc.message,
        ) from None
    return MessageResponse(message=message)
