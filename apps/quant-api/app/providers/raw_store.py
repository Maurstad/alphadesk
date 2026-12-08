"""Raw payload store: unchanged provider responses on local disk.

The store only writes and reads bytes it is given. It never fetches data and never
opens a network connection. Payloads live outside the repository under one directory
per source (`<root>/<source>/<yyyy>/<mm>/<dd>/<sha256>.<ext>`), so a licensed source's
files can be found and removed as one tree (see docs/LICENSED_DATA_PURGE_DESIGN.md).

Files are content-addressed: the same bytes fetched on the same UTC day map to the same
path, so storing twice is idempotent. Writes go to a temporary file first and are then
renamed, so a crash never leaves a partial payload under its final name.

Symlinks: the configured root is resolved once. Below it, no directory or file may be a
symbolic link; reads open the file with `O_NOFOLLOW`. A planted link that points outside
the root therefore makes `save` and `read` fail instead of writing or reading elsewhere.
"""

from __future__ import annotations

import hashlib
import os
import re
import tempfile
from datetime import UTC, datetime
from pathlib import Path, PurePosixPath

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.models.market import DataSource

_EXTENSION = re.compile(r"^[a-z0-9]{1,10}$")


class RawStoreError(Exception):
    """The raw store is not configured, or a stored payload is missing or corrupted."""


class RawPayloadRecord(BaseModel):
    """Where a payload was stored, its hash and when it was fetched."""

    model_config = ConfigDict(frozen=True)

    source: DataSource
    relative_path: str = Field(min_length=1)
    sha256: str = Field(pattern=r"^[0-9a-f]{64}$")
    size_bytes: int = Field(ge=0)
    fetched_at: datetime

    @field_validator("fetched_at")
    @classmethod
    def _tz_aware(cls, value: datetime) -> datetime:
        if value.tzinfo is None:
            raise ValueError("fetched_at must be timezone-aware")
        return value.astimezone(UTC)

    @property
    def source_reference(self) -> str:
        """Value for a record's `source_reference`: path and hash, no payload content."""
        return f"raw:{self.relative_path}#sha256={self.sha256}"


class RawStore:
    def __init__(self, root: Path | None) -> None:
        if root is None:
            raise RawStoreError("raw store is not configured (QUANT_API_RAW_STORE_DIR)")
        if not root.is_absolute():
            raise RawStoreError("raw store root must be an absolute path")
        self._root = root.resolve()

    def _checked(self, relative: PurePosixPath) -> Path:
        """Absolute path for `relative`; refuses symlinks and anything outside the root."""
        if relative.is_absolute() or any(part in ("", ".", "..") for part in relative.parts):
            raise RawStoreError("invalid relative path")
        current = self._root
        for part in relative.parts:
            current = current / part
            if current.is_symlink():
                raise RawStoreError("symbolic links are not allowed in the raw store")
        if not current.resolve(strict=False).is_relative_to(self._root):
            raise RawStoreError("path escapes the raw store root")
        return current

    def source_dir(self, source: DataSource) -> Path:
        """The directory that holds every payload of one source."""
        return self._root / source.value

    def save(
        self, source: DataSource, payload: bytes, *, fetched_at: datetime, extension: str
    ) -> RawPayloadRecord:
        if fetched_at.tzinfo is None:
            raise RawStoreError("fetched_at must be timezone-aware")
        if not _EXTENSION.match(extension):
            raise RawStoreError("extension must be 1-10 lowercase letters or digits")
        digest = hashlib.sha256(payload).hexdigest()
        day = fetched_at.astimezone(UTC)
        relative = PurePosixPath(
            source.value, f"{day:%Y}", f"{day:%m}", f"{day:%d}", f"{digest}.{extension}"
        )
        target = self._checked(relative)
        if not target.exists():
            target.parent.mkdir(parents=True, exist_ok=True)
            # Re-check after creating directories, in case a link appeared meanwhile.
            target = self._checked(relative)
            fd, tmp_name = tempfile.mkstemp(dir=target.parent, prefix=".tmp-")
            try:
                with os.fdopen(fd, "wb") as handle:
                    handle.write(payload)
                    handle.flush()
                    os.fsync(handle.fileno())
                os.replace(tmp_name, target)
            except BaseException:
                Path(tmp_name).unlink(missing_ok=True)
                raise
        return RawPayloadRecord(
            source=source,
            relative_path=str(relative),
            sha256=digest,
            size_bytes=len(payload),
            fetched_at=day,
        )

    def read(self, record: RawPayloadRecord) -> bytes:
        """Return a stored payload after checking it against its recorded hash."""
        relative = PurePosixPath(record.relative_path)
        if relative.is_absolute() or relative.parts[0] != record.source.value:
            raise RawStoreError("path does not belong to the record's source")
        target = self._checked(relative)
        try:
            fd = os.open(target, os.O_RDONLY | os.O_NOFOLLOW)
        except FileNotFoundError as exc:
            raise RawStoreError("raw payload is missing") from exc
        except OSError as exc:  # ELOOP: the final component became a symlink
            raise RawStoreError("raw payload could not be opened safely") from exc
        with os.fdopen(fd, "rb") as handle:
            payload = handle.read()
        if hashlib.sha256(payload).hexdigest() != record.sha256:
            raise RawStoreError("raw payload does not match its recorded hash")
        return payload
