import hashlib
import logging
import secrets
import uuid
from datetime import UTC, datetime, timedelta

from sqlalchemy import func, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.config import settings
from app.mail import (
    MailDeliveryError,
    Mailer,
    password_reset_email,
    verification_email,
)
from app.models import AuthRateEvent, EmailVerificationToken, PasswordResetToken, User
from app.security import hash_password

logger = logging.getLogger(__name__)

NEUTRAL_RESET_MESSAGE = "If an account exists for that email, a reset code has been sent."
INVALID_CODE_MESSAGE = "That reset code is invalid or has expired."
INVALID_VERIFICATION_MESSAGE = "That verification code is invalid or has expired."
MAIL_UNAVAILABLE_MESSAGE = "We could not send the verification email. Try again in a moment."


class RecoveryRejected(Exception):
    def __init__(self, message: str) -> None:
        self.message = message
        super().__init__(message)


class EmailInUse(RecoveryRejected):
    def __init__(self) -> None:
        super().__init__("That email can't be used.")


class RateLimited(RecoveryRejected):
    def __init__(self) -> None:
        super().__init__("Try again later.")


class MailUnavailable(RecoveryRejected):
    def __init__(self) -> None:
        super().__init__(MAIL_UNAVAILABLE_MESSAGE)


def code_hash(raw: str) -> str:
    return hashlib.sha256(raw.encode("utf-8")).hexdigest()


def new_verification_code() -> str:
    return f"{secrets.randbelow(1_000_000):06d}"


def _flush_reserved(db: Session) -> None:
    db.flush()


def _reserve_unique(db: Session, make_token) -> str | None:
    """Insert one unused code. A unique-hash collision retries inside a savepoint."""
    for _ in range(5):
        raw = new_verification_code()
        nested = db.begin_nested()
        db.add(make_token(raw))
        try:
            _flush_reserved(db)
        except IntegrityError:
            nested.rollback()
            continue
        nested.commit()
        return raw
    logger.warning("could not reserve a unique code")
    return None


def _now() -> datetime:
    return datetime.now(UTC)


def _aware(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value


def _subject(value: str) -> str:
    return hashlib.sha256(value.encode("utf-8")).hexdigest()


def _limited(db: Session, scope: str, subject: str, *, attempt: bool) -> bool:
    limit = settings.auth_attempt_limit if attempt else settings.auth_request_limit
    window = (
        settings.auth_attempt_window_minutes
        if attempt
        else settings.auth_request_window_minutes
    )
    cutoff = _now() - timedelta(minutes=window)
    count = db.scalar(
        select(func.count())
        .select_from(AuthRateEvent)
        .where(
            AuthRateEvent.scope == scope,
            AuthRateEvent.subject == subject,
            AuthRateEvent.created_at >= cutoff,
        )
    )
    return int(count or 0) >= limit


def _record(db: Session, scope: str, subject: str) -> None:
    _pending(db, scope, subject)
    db.commit()


def _pending(db: Session, scope: str, subject: str) -> None:
    db.add(AuthRateEvent(scope=scope, subject=_subject(subject), created_at=_now()))


def _release_latest(db: Session, scope: str, subject: str) -> None:
    row = db.scalar(
        select(AuthRateEvent)
        .where(
            AuthRateEvent.scope == scope,
            AuthRateEvent.subject == _subject(subject),
        )
        .order_by(AuthRateEvent.id.desc())
        .limit(1)
    )
    if row is not None:
        db.delete(row)
        db.commit()


def _guard(db: Session, scope: str, subject: str, *, attempt: bool) -> None:
    if _limited(db, scope, _subject(subject), attempt=attempt):
        raise RateLimited()


def request_password_reset(db: Session, mailer: Mailer, email: str, client_host: str) -> None:
    """Always returns normally. Callers answer with the same neutral message."""
    email_key = f"forgot-email:{email}"
    host_key = f"forgot-ip:{client_host}"
    if _limited(db, "forgot", _subject(email_key), attempt=False) or _limited(
        db, "forgot", _subject(host_key), attempt=False
    ):
        return
    _record(db, "forgot", email_key)
    _record(db, "forgot", host_key)

    user = db.scalar(
        select(User).where(User.email == email, User.email_verified.is_(True))
    )
    if user is None:
        return

    now = _now()
    db.execute(
        update(PasswordResetToken)
        .where(
            PasswordResetToken.user_id == user.id,
            PasswordResetToken.used_at.is_(None),
        )
        .values(used_at=now)
    )
    raw = _reserve_unique(
        db,
        lambda code: PasswordResetToken(
            user_id=user.id,
            token_hash=code_hash(code),
            expires_at=now + timedelta(minutes=settings.reset_code_minutes),
        ),
    )
    if raw is None:
        db.rollback()
        logger.warning("password reset email was not sent")
        _release_latest(db, "forgot", email_key)
        _release_latest(db, "forgot", host_key)
        return
    try:
        mailer.send(password_reset_email(email, raw, settings.reset_code_minutes))
        db.commit()
    except MailDeliveryError:
        db.rollback()
        logger.warning("password reset email was not sent")
        _release_latest(db, "forgot", email_key)
        _release_latest(db, "forgot", host_key)


def reset_password(db: Session, email: str, code: str, new_password: str, client_host: str) -> None:
    email_key = f"reset-email:{email}"
    host_key = f"reset-ip:{client_host}"
    if _limited(db, "reset", _subject(email_key), attempt=True) or _limited(
        db, "reset", _subject(host_key), attempt=True
    ):
        raise RecoveryRejected(INVALID_CODE_MESSAGE)

    now = _now()
    digest = code_hash(code)
    result = db.execute(
        update(PasswordResetToken)
        .where(
            PasswordResetToken.token_hash == digest,
            PasswordResetToken.used_at.is_(None),
        )
        .values(used_at=now)
    )
    if result.rowcount != 1:
        db.rollback()
        _record(db, "reset", email_key)
        _record(db, "reset", host_key)
        raise RecoveryRejected(INVALID_CODE_MESSAGE)

    token = db.scalar(select(PasswordResetToken).where(PasswordResetToken.token_hash == digest))
    user = db.get(User, token.user_id) if token is not None else None
    matches = (
        token is not None
        and user is not None
        and user.email_verified
        and user.email == email
        and _aware(token.expires_at) > now
    )
    if not matches or user is None:
        db.commit()
        _record(db, "reset", email_key)
        _record(db, "reset", host_key)
        raise RecoveryRejected(INVALID_CODE_MESSAGE)

    user.password_hash = hash_password(new_password)
    user.token_version = user.token_version + 1
    db.execute(
        update(PasswordResetToken)
        .where(
            PasswordResetToken.user_id == user.id,
            PasswordResetToken.id != token.id,
            PasswordResetToken.used_at.is_(None),
        )
        .values(used_at=now)
    )
    db.commit()


def request_email_verification(
    db: Session,
    mailer: Mailer,
    user: User,
    email: str,
    client_host: str,
) -> str:
    user_key = f"user:{user.id}"
    host_key = f"ip:{client_host}"
    _guard(db, "verify", user_key, attempt=False)
    _guard(db, "verify", host_key, attempt=False)
    owner = db.scalar(select(User).where(User.email == email, User.id != user.id))
    if owner is not None:
        raise EmailInUse()
    if user.email == email and user.email_verified:
        return "This recovery email is already verified."

    now = _now()
    if not user.email_verified:
        user.email = email
        user.email_verified = False
    db.execute(
        update(EmailVerificationToken)
        .where(
            EmailVerificationToken.user_id == user.id,
            EmailVerificationToken.used_at.is_(None),
        )
        .values(used_at=now)
    )
    raw = _reserve_unique(
        db,
        lambda code: EmailVerificationToken(
            id=uuid.uuid4(),
            user_id=user.id,
            email=email,
            token_hash=code_hash(code),
            expires_at=now + timedelta(minutes=settings.reset_code_minutes),
        ),
    )
    if raw is None:
        db.rollback()
        logger.warning("verification email was not sent")
        raise MailUnavailable() from None
    _pending(db, "verify", user_key)
    _pending(db, "verify", host_key)
    try:
        mailer.send(verification_email(email, raw, settings.reset_code_minutes))
    except MailDeliveryError:
        db.rollback()
        logger.warning("verification email was not sent")
        raise MailUnavailable() from None
    db.commit()
    return "A verification code has been sent."


def confirm_email(
    db: Session,
    user: User,
    email: str,
    code: str,
    client_host: str,
) -> None:
    fail_user = f"verify-fail:{user.id}"
    fail_host = f"verify-fail-ip:{client_host}"
    if _limited(db, "verify-fail", _subject(fail_user), attempt=True) or _limited(
        db, "verify-fail", _subject(fail_host), attempt=True
    ):
        raise RecoveryRejected(INVALID_VERIFICATION_MESSAGE)

    now = _now()
    digest = code_hash(code)
    result = db.execute(
        update(EmailVerificationToken)
        .where(
            EmailVerificationToken.token_hash == digest,
            EmailVerificationToken.user_id == user.id,
            EmailVerificationToken.used_at.is_(None),
        )
        .values(used_at=now)
    )
    if result.rowcount != 1:
        db.rollback()
        _record(db, "verify-fail", fail_user)
        _record(db, "verify-fail", fail_host)
        raise RecoveryRejected(INVALID_VERIFICATION_MESSAGE)

    token = db.scalar(
        select(EmailVerificationToken).where(EmailVerificationToken.token_hash == digest)
    )
    if token is None or token.email != email or _aware(token.expires_at) <= now:
        db.commit()
        _record(db, "verify-fail", fail_user)
        _record(db, "verify-fail", fail_host)
        raise RecoveryRejected(INVALID_VERIFICATION_MESSAGE)

    owner = db.scalar(select(User).where(User.email == email, User.id != user.id))
    if owner is not None:
        db.rollback()
        raise EmailInUse()

    user.email = email
    user.email_verified = True
    db.execute(
        update(EmailVerificationToken)
        .where(
            EmailVerificationToken.user_id == user.id,
            EmailVerificationToken.id != token.id,
            EmailVerificationToken.used_at.is_(None),
        )
        .values(used_at=now)
    )
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise EmailInUse() from None


def issue_registration_verification(db: Session, mailer: Mailer, user: User) -> None:
    """Send a code for an email already stored on a new account.

    A delivery failure removes the unused code and leaves the account usable.
    """
    if user.email is None:
        return
    now = _now()
    raw = _reserve_unique(
        db,
        lambda code: EmailVerificationToken(
            user_id=user.id,
            email=user.email or "",
            token_hash=code_hash(code),
            expires_at=now + timedelta(minutes=settings.reset_code_minutes),
        ),
    )
    if raw is None:
        db.rollback()
        logger.warning("registration verification email was not sent")
        return
    try:
        mailer.send(verification_email(user.email, raw, settings.reset_code_minutes))
        db.commit()
    except MailDeliveryError:
        db.rollback()
        logger.warning("registration verification email was not sent")
