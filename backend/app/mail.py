import logging
import smtplib
from dataclasses import dataclass
from email.message import EmailMessage

from app.config import Settings, settings

logger = logging.getLogger(__name__)


class MailDeliveryError(Exception):
    """Raised when a message cannot be handed to the mail transport."""


@dataclass(frozen=True)
class MailMessage:
    to: str
    subject: str
    body: str


class Mailer:
    def send(self, message: MailMessage) -> None:
        raise NotImplementedError


class SmtpMailer(Mailer):
    def __init__(self, config: Settings) -> None:
        self._config = config

    def send(self, message: MailMessage) -> None:
        host = self._config.smtp_host.strip()
        sender = self._config.smtp_from.strip()
        username = self._config.smtp_username.strip()
        password = self._config.smtp_password
        if not host or not sender or not username or not password:
            raise MailDeliveryError("SMTP is not configured")
        email = EmailMessage()
        email["From"] = sender
        email["To"] = message.to
        email["Subject"] = message.subject
        email.set_content(message.body)
        try:
            with smtplib.SMTP(host, self._config.smtp_port, timeout=10) as smtp:
                if self._config.smtp_tls:
                    smtp.starttls()
                smtp.login(username, password)
                smtp.send_message(email)
        except (OSError, smtplib.SMTPException) as exc:
            logger.warning("email delivery failed: %s", type(exc).__name__)
            raise MailDeliveryError("email delivery failed") from None


class RecordingMailer(Mailer):
    """Test double. Stores messages in memory and never opens a socket."""

    def __init__(self) -> None:
        self.messages: list[MailMessage] = []

    def send(self, message: MailMessage) -> None:
        self.messages.append(message)


class FailingMailer(Mailer):
    def send(self, message: MailMessage) -> None:
        raise MailDeliveryError("email delivery failed")


def verification_email(to: str, code: str, minutes: int) -> MailMessage:
    return MailMessage(
        to=to,
        subject="Verify your PuzzleRush email",
        body=(
            "Enter this code in PuzzleRush to verify your recovery email.\n\n"
            f"{code}\n\n"
            f"The code expires in {minutes} minutes and works only once.\n"
            "If you did not ask for this, you can ignore this email.\n"
        ),
    )


def password_reset_email(to: str, code: str, minutes: int) -> MailMessage:
    return MailMessage(
        to=to,
        subject="Reset your PuzzleRush password",
        body=(
            "Enter this code in PuzzleRush to choose a new password.\n\n"
            f"{code}\n\n"
            f"The code expires in {minutes} minutes and works only once.\n"
            "If you did not ask for this, you can ignore this email.\n"
        ),
    )


def build_mailer(config: Settings | None = None) -> Mailer:
    return SmtpMailer(config or settings)


def get_mailer() -> Mailer:
    return build_mailer()
