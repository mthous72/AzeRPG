"""Expected failures, named by what went wrong.

Services and engines raise these instead of a bare ValueError. The API turns
each one into the same response, with the status its class names
(`app/api/errors.py`). The message is shown to the client, so it never quotes
model output or secrets.
"""


class DomainError(Exception):
    """An expected failure whose message is safe to show the client."""

    status_code = 400

    def __init__(self, message: str, *, code: str | None = None) -> None:
        super().__init__(message)
        # A stable identifier for clients and logs, when the status alone is not enough.
        self.code = code


class NotFoundError(DomainError):
    """Something the request names does not exist."""

    status_code = 404


class ConflictError(DomainError):
    """The request is valid but clashes with the current state."""

    status_code = 409


class InvalidInputError(DomainError, ValueError):
    """The request's content is not acceptable.

    It is also a ValueError, as the checks it replaces raised one.
    """

    status_code = 422


class UnavailableError(DomainError):
    """Something the request needs is unavailable for now."""

    status_code = 503
