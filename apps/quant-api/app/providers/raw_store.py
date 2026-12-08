"""Raw payload store: unchanged provider responses on local disk.

The store only writes and reads bytes it is given. It never fetches data and never
opens a network connection. Payloads live outside the repository under one directory
per source (`<root>/<source>/<yyyy>/<mm>/<dd>/<sha256>.<ext>`), so a licensed source's
files can be found and removed as one tree (see docs/LICENSED_DATA_PURGE_DESIGN.md).

Files are content-addressed: the same bytes fetched on the same UTC day map to the same
path, so storing twice is idempotent. Writes go to a temporary file first and are then
renamed, so a crash never leaves a partial payload under its final name.

Path safety: the configured root is resolved once, when the store is created; the
directories above it are trusted. Below the root every operation is relative to an open
directory descriptor. Each path component is opened with `O_DIRECTORY | O_NOFOLLOW`
from the descriptor of its parent, the temporary file is created with
`O_CREAT | O_EXCL | O_NOFOLLOW` in the descriptor of the day directory, and the final
rename and any cleanup use that same descriptor. Swapping a directory for a symbolic
link after a check therefore cannot redirect a write or read outside the root: the
operation either stays in the directory already opened or fails. A symbolic link
anywhere below the root makes `save` and `read` fail. On a platform without these
descriptor-relative operations the store refuses to start (fail closed).
"""

from __future__ import annotations

import errno
import hashlib
import os
import re
import secrets
import stat
from collections.abc import Iterator
from contextlib import contextmanager
from datetime import UTC, datetime
from pathlib import Path, PurePosixPath

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.models.market import DataSource

_EXTENSION = re.compile(r"^[a-z0-9]{1,10}$")
_DIR_MODE = 0o700
_FILE_MODE = 0o600
_LINK_ERRNOS = (errno.ELOOP, errno.ENOTDIR, errno.EMLINK)


class RawStoreError(Exception):
    """The raw store is not configured, or a stored payload is missing or corrupted."""


def _platform_is_safe() -> bool:
    """Whether every descriptor-relative operation the store relies on is available."""
    needed = (os.open, os.mkdir, os.rename, os.unlink, os.stat)
    return (
        all(func in os.supports_dir_fd for func in needed)
        and hasattr(os, "O_NOFOLLOW")
        and hasattr(os, "O_DIRECTORY")
    )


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
        if not _platform_is_safe():
            raise RawStoreError(
                "this platform lacks O_NOFOLLOW/O_DIRECTORY or directory-relative file "
                "operations; the raw store cannot guarantee path safety"
            )
        self._root = root.resolve()

    def source_dir(self, source: DataSource) -> Path:
        """The directory that holds every payload of one source."""
        return self._root / source.value

    @contextmanager
    def _open_dir(self, parts: tuple[str, ...], *, create: bool) -> Iterator[int]:
        """Descriptor of `<root>/<parts...>`, opened one component at a time.

        Each component is opened relative to its parent's descriptor with
        `O_DIRECTORY | O_NOFOLLOW`, so a symbolic link at any level fails with
        ELOOP/ENOTDIR instead of being followed.
        """
        if any(part in ("", ".", "..") or "/" in part for part in parts):
            raise RawStoreError("invalid relative path")
        flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW | getattr(os, "O_CLOEXEC", 0)
        if create:
            self._root.mkdir(mode=_DIR_MODE, parents=True, exist_ok=True)
        try:
            fd = os.open(self._root, flags)
        except FileNotFoundError as exc:
            raise RawStoreError("raw payload is missing") from exc
        except OSError as exc:
            raise RawStoreError("raw store root could not be opened safely") from exc
        try:
            for part in parts:
                if create:
                    try:
                        os.mkdir(part, _DIR_MODE, dir_fd=fd)
                    except FileExistsError:
                        pass
                try:
                    child = os.open(part, flags, dir_fd=fd)
                except FileNotFoundError as exc:
                    raise RawStoreError("raw payload is missing") from exc
                except OSError as exc:
                    if exc.errno in _LINK_ERRNOS:
                        raise RawStoreError(
                            "symbolic links are not allowed in the raw store"
                        ) from exc
                    raise RawStoreError("raw store directory could not be opened") from exc
                os.close(fd)
                fd = child
            yield fd
        finally:
            os.close(fd)

    @staticmethod
    def _open_payload(name: str, dir_fd: int) -> int | None:
        """Descriptor of an existing regular payload file, or None if there is none."""
        flags = os.O_RDONLY | os.O_NOFOLLOW | getattr(os, "O_CLOEXEC", 0)
        try:
            fd = os.open(name, flags, dir_fd=dir_fd)
        except FileNotFoundError:
            try:
                os.stat(name, dir_fd=dir_fd, follow_symlinks=False)
            except FileNotFoundError:
                return None
            raise RawStoreError("symbolic links are not allowed in the raw store") from None
        except OSError as exc:
            if exc.errno in _LINK_ERRNOS:
                raise RawStoreError("symbolic links are not allowed in the raw store") from exc
            raise RawStoreError("raw payload could not be opened safely") from exc
        if not stat.S_ISREG(os.fstat(fd).st_mode):
            os.close(fd)
            raise RawStoreError("raw payload is not a regular file")
        return fd

    @staticmethod
    def _read_all(fd: int) -> bytes:
        with os.fdopen(fd, "rb") as handle:
            return handle.read()

    def save(
        self, source: DataSource, payload: bytes, *, fetched_at: datetime, extension: str
    ) -> RawPayloadRecord:
        if fetched_at.tzinfo is None:
            raise RawStoreError("fetched_at must be timezone-aware")
        if not _EXTENSION.match(extension):
            raise RawStoreError("extension must be 1-10 lowercase letters or digits")
        digest = hashlib.sha256(payload).hexdigest()
        day = fetched_at.astimezone(UTC)
        directories = (source.value, f"{day:%Y}", f"{day:%m}", f"{day:%d}")
        name = f"{digest}.{extension}"
        with self._open_dir(directories, create=True) as dir_fd:
            existing = self._open_payload(name, dir_fd)
            if existing is not None:
                if hashlib.sha256(self._read_all(existing)).hexdigest() != digest:
                    raise RawStoreError("stored raw payload does not match its name")
            else:
                self._write_new(name, payload, dir_fd)
        return RawPayloadRecord(
            source=source,
            relative_path=str(PurePosixPath(*directories, name)),
            sha256=digest,
            size_bytes=len(payload),
            fetched_at=day,
        )

    @staticmethod
    def _write_new(name: str, payload: bytes, dir_fd: int) -> None:
        """Write to a fresh temporary file in `dir_fd`, then rename it into place there."""
        tmp_name = f".tmp-{secrets.token_hex(16)}"
        flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW | getattr(os, "O_CLOEXEC", 0)
        try:
            fd = os.open(tmp_name, flags, _FILE_MODE, dir_fd=dir_fd)
        except OSError as exc:
            raise RawStoreError("temporary file could not be created safely") from exc
        try:
            with os.fdopen(fd, "wb") as handle:
                handle.write(payload)
                handle.flush()
                os.fsync(handle.fileno())
            # Both names are resolved in the already-open day directory. rename(2) never
            # follows a link at the destination: it replaces the link itself.
            os.rename(tmp_name, name, src_dir_fd=dir_fd, dst_dir_fd=dir_fd)
        except BaseException:
            try:
                os.unlink(tmp_name, dir_fd=dir_fd)
            except FileNotFoundError:
                pass
            raise
        os.fsync(dir_fd)

    def read(self, record: RawPayloadRecord) -> bytes:
        """Return a stored payload after checking it against its recorded hash."""
        relative = PurePosixPath(record.relative_path)
        parts = relative.parts
        if relative.is_absolute() or len(parts) < 2 or parts[0] != record.source.value:
            raise RawStoreError("path does not belong to the record's source")
        if any(part in ("", ".", "..") for part in parts):
            raise RawStoreError("invalid relative path")
        with self._open_dir(parts[:-1], create=False) as dir_fd:
            fd = self._open_payload(parts[-1], dir_fd)
            if fd is None:
                raise RawStoreError("raw payload is missing")
            payload = self._read_all(fd)
        if hashlib.sha256(payload).hexdigest() != record.sha256:
            raise RawStoreError("raw payload does not match its recorded hash")
        return payload
