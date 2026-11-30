"""Shared API schemas."""

from __future__ import annotations

from pydantic import BaseModel, ConfigDict


class ErrorBody(BaseModel):
    model_config = ConfigDict(frozen=True)

    code: str
    message: str
    request_id: str


class ErrorResponse(BaseModel):
    """Every error returned by the API has this shape."""

    model_config = ConfigDict(frozen=True)

    error: ErrorBody
