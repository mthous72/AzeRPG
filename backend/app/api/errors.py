"""The one HTTP response for every domain error."""

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse

from app.domain.errors import DomainError


def domain_error_response(_: Request, exc: Exception) -> JSONResponse:
    """`{"detail": message}` with the error's status, plus its `code` when it has one."""
    assert isinstance(exc, DomainError)
    content = {"detail": str(exc)}
    if exc.code is not None:
        content["code"] = exc.code
    return JSONResponse(status_code=exc.status_code, content=content)


def register_error_handlers(app: FastAPI) -> None:
    app.add_exception_handler(DomainError, domain_error_response)
