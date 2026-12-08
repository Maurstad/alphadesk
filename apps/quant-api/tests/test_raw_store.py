from __future__ import annotations

import errno
import hashlib
import os
import secrets
import stat
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

import pytest

from app.models.market import DataSource
from app.providers.raw_store import RawPayloadRecord, RawStore, RawStoreError

FETCHED = datetime(2000, 1, 3, 23, 30, tzinfo=UTC)
PAYLOAD = b'{"synthetic": "DEMO-A", "value": 1}'


def test_save_is_content_addressed_per_source_and_day(tmp_path: Path) -> None:
    store = RawStore(tmp_path)
    record = store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    digest = hashlib.sha256(PAYLOAD).hexdigest()
    assert record.sha256 == digest
    assert record.relative_path == f"sec_edgar/2000/01/03/{digest}.json"
    assert record.size_bytes == len(PAYLOAD)
    assert (tmp_path / record.relative_path).read_bytes() == PAYLOAD
    assert record.source_reference == f"raw:{record.relative_path}#sha256={digest}"
    assert store.source_dir(DataSource.SEC_EDGAR) == tmp_path / "sec_edgar"


def test_saving_twice_is_idempotent_and_deterministic(tmp_path: Path) -> None:
    store = RawStore(tmp_path)
    first = store.save(DataSource.FX_PROVIDER, PAYLOAD, fetched_at=FETCHED, extension="json")
    second = store.save(DataSource.FX_PROVIDER, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert first == second
    files = [p for p in tmp_path.rglob("*") if p.is_file()]
    assert len(files) == 1


def test_day_folder_uses_utc(tmp_path: Path) -> None:
    from datetime import timedelta, timezone

    oslo_morning = datetime(2000, 1, 4, 0, 30, tzinfo=timezone(timedelta(hours=1)))
    record = RawStore(tmp_path).save(
        DataSource.MANUAL, PAYLOAD, fetched_at=oslo_morning, extension="json"
    )
    assert record.relative_path.startswith("manual/2000/01/03/")
    assert record.fetched_at == datetime(2000, 1, 3, 23, 30, tzinfo=UTC)


def test_read_verifies_hash(tmp_path: Path) -> None:
    store = RawStore(tmp_path)
    record = store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert store.read(record) == PAYLOAD
    (tmp_path / record.relative_path).write_bytes(b"tampered")
    with pytest.raises(RawStoreError, match="hash"):
        store.read(record)
    (tmp_path / record.relative_path).unlink()
    with pytest.raises(RawStoreError, match="missing"):
        store.read(record)


def test_read_refuses_paths_outside_the_source(tmp_path: Path) -> None:
    store = RawStore(tmp_path)
    for path in ("../etc/passwd", "/etc/passwd", "fx_provider/2000/01/03/x.json"):
        record = RawPayloadRecord(
            source=DataSource.SEC_EDGAR,
            relative_path=path,
            sha256="0" * 64,
            size_bytes=0,
            fetched_at=FETCHED,
        )
        with pytest.raises(RawStoreError):
            store.read(record)


def test_fails_closed_without_configuration_or_with_bad_input(tmp_path: Path) -> None:
    with pytest.raises(RawStoreError, match="not configured"):
        RawStore(None)
    with pytest.raises(RawStoreError):
        RawStore(Path("relative/dir"))
    store = RawStore(tmp_path)
    with pytest.raises(RawStoreError):
        store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=datetime(2000, 1, 3), extension="json")  # noqa: DTZ001
    with pytest.raises(RawStoreError):
        store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="../x")


def test_raw_store_has_no_network_code() -> None:
    import app.providers.raw_store as module

    source = Path(module.__file__).read_text(encoding="utf-8")
    for forbidden in ("httpx", "urllib", "socket", "requests"):
        assert forbidden not in source


def test_symlinked_source_directory_is_refused(tmp_path: Path) -> None:
    root, outside = tmp_path / "root", tmp_path / "outside"
    root.mkdir()
    outside.mkdir()
    (root / "sec_edgar").symlink_to(outside, target_is_directory=True)
    with pytest.raises(RawStoreError, match="symbolic"):
        RawStore(root).save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert list(outside.rglob("*")) == []


def test_symlinked_day_directory_is_refused(tmp_path: Path) -> None:
    root, outside = tmp_path / "root", tmp_path / "outside"
    (root / "sec_edgar" / "2000" / "01").mkdir(parents=True)
    outside.mkdir()
    (root / "sec_edgar" / "2000" / "01" / "03").symlink_to(outside, target_is_directory=True)
    with pytest.raises(RawStoreError):
        RawStore(root).save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert list(outside.rglob("*")) == []


def test_symlinked_payload_file_is_refused_on_save_and_read(tmp_path: Path) -> None:
    root = tmp_path / "root"
    store = RawStore(root)
    record = store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    secret = tmp_path / "secret.txt"
    secret.write_bytes(PAYLOAD)  # same bytes, so only the link check can stop the read
    target = root / record.relative_path
    target.unlink()
    target.symlink_to(secret)
    with pytest.raises(RawStoreError, match="symbolic"):
        store.read(record)
    with pytest.raises(RawStoreError, match="symbolic"):
        store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert secret.read_bytes() == PAYLOAD


def test_dangling_symlink_is_refused(tmp_path: Path) -> None:
    root = tmp_path / "root"
    store = RawStore(root)
    digest = hashlib.sha256(PAYLOAD).hexdigest()
    day = root / "sec_edgar" / "2000" / "01" / "03"
    day.mkdir(parents=True)
    (day / f"{digest}.json").symlink_to(tmp_path / "would-be-created.json")
    with pytest.raises(RawStoreError):
        store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert not (tmp_path / "would-be-created.json").exists()


def test_symlinked_root_is_resolved_once_and_allowed(tmp_path: Path) -> None:
    real = tmp_path / "real"
    real.mkdir()
    link = tmp_path / "link"
    link.symlink_to(real, target_is_directory=True)
    store = RawStore(link)
    record = store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert (real / record.relative_path).read_bytes() == PAYLOAD
    assert store.read(record) == PAYLOAD


# --- Descriptor-relative safety: path swaps and races (simulated in-process) ---

DIGEST = hashlib.sha256(PAYLOAD).hexdigest()


def _swap_for_link(directory: Path, outside: Path) -> Path:
    """Move `directory` aside and put a symlink to `outside` in its place."""
    moved = directory.with_name(directory.name + "-moved")
    directory.rename(moved)
    directory.symlink_to(outside, target_is_directory=True)
    return moved


def test_component_swapped_for_link_during_walk_is_refused(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    root, outside = tmp_path / "root", tmp_path / "outside"
    (root / "sec_edgar" / "2000").mkdir(parents=True)
    outside.mkdir()
    store = RawStore(root)  # platform check runs before os.open is patched
    real_open = os.open

    def racing_open(path: Any, flags: int, *args: Any, **kwargs: Any) -> int:
        if path == "2000" and not (root / "sec_edgar" / "2000").is_symlink():
            _swap_for_link(root / "sec_edgar" / "2000", outside)
        return real_open(path, flags, *args, **kwargs)

    monkeypatch.setattr(os, "open", racing_open)
    with pytest.raises(RawStoreError, match="symbolic"):
        store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert list(outside.rglob("*")) == []


def test_day_directory_swapped_after_open_keeps_write_inside_root(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    root, outside = tmp_path / "root", tmp_path / "outside"
    outside.mkdir()
    day = root / "sec_edgar" / "2000" / "01" / "03"
    store = RawStore(root)
    real_open = os.open
    moved: list[Path] = []

    def racing_open(path: Any, flags: int, *args: Any, **kwargs: Any) -> int:
        if isinstance(path, str) and path.startswith(".tmp-") and not moved:
            moved.append(_swap_for_link(day, outside))
        return real_open(path, flags, *args, **kwargs)

    monkeypatch.setattr(os, "open", racing_open)
    store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert list(outside.rglob("*")) == []
    assert [p.name for p in moved[0].iterdir()] == [f"{DIGEST}.json"]
    assert (moved[0] / f"{DIGEST}.json").read_bytes() == PAYLOAD


def test_link_planted_at_final_name_before_rename_is_replaced_not_followed(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    root = tmp_path / "root"
    victim = tmp_path / "victim.txt"
    victim.write_bytes(b"do not touch")
    store = RawStore(root)
    real_rename = os.rename

    def racing_rename(src: Any, dst: Any, *args: Any, **kwargs: Any) -> None:
        planted = root / "sec_edgar" / "2000" / "01" / "03" / str(dst)
        planted.symlink_to(victim)
        real_rename(src, dst, *args, **kwargs)

    monkeypatch.setattr(os, "rename", racing_rename)
    record = store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    final = root / record.relative_path
    assert victim.read_bytes() == b"do not touch"
    assert not final.is_symlink()
    assert final.read_bytes() == PAYLOAD


def test_link_at_temporary_name_is_not_followed(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    root = tmp_path / "root"
    victim = tmp_path / "victim.txt"
    victim.write_bytes(b"do not touch")
    day = root / "sec_edgar" / "2000" / "01" / "03"
    day.mkdir(parents=True)
    monkeypatch.setattr(secrets, "token_hex", lambda _n: "fixed")
    (day / ".tmp-fixed").symlink_to(victim)
    with pytest.raises(RawStoreError, match="temporary"):
        RawStore(root).save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert victim.read_bytes() == b"do not touch"
    assert (day / ".tmp-fixed").is_symlink()


def test_failed_write_leaves_no_temporary_file(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    root = tmp_path / "root"
    store = RawStore(root)

    def failing_rename(*_args: Any, **_kwargs: Any) -> None:
        raise OSError(errno.EIO, "simulated failure")

    monkeypatch.setattr(os, "rename", failing_rename)
    with pytest.raises(OSError, match="simulated"):
        store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert [p for p in root.rglob("*") if p.is_file()] == []


def test_read_refuses_directory_swapped_for_link(tmp_path: Path) -> None:
    root, outside = tmp_path / "root", tmp_path / "outside"
    store = RawStore(root)
    record = store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    outside.mkdir()
    (outside / f"{DIGEST}.json").write_bytes(PAYLOAD)  # same bytes: only the link check helps
    _swap_for_link(root / "sec_edgar" / "2000" / "01" / "03", outside)
    with pytest.raises(RawStoreError, match="symbolic"):
        store.read(record)


def test_root_swapped_for_link_after_start_is_refused(tmp_path: Path) -> None:
    root, outside = tmp_path / "root", tmp_path / "outside"
    root.mkdir()
    outside.mkdir()
    store = RawStore(root)
    _swap_for_link(root, outside)
    with pytest.raises(RawStoreError, match="root"):
        store.save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")
    assert list(outside.rglob("*")) == []


def test_regular_file_where_directory_belongs_is_refused(tmp_path: Path) -> None:
    root = tmp_path / "root"
    root.mkdir()
    (root / "sec_edgar").write_bytes(b"not a directory")
    with pytest.raises(RawStoreError):
        RawStore(root).save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")


def test_directory_at_payload_name_is_refused(tmp_path: Path) -> None:
    root = tmp_path / "root"
    (root / "sec_edgar" / "2000" / "01" / "03" / f"{DIGEST}.json").mkdir(parents=True)
    with pytest.raises(RawStoreError, match="regular file"):
        RawStore(root).save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")


def test_existing_file_with_wrong_content_is_refused(tmp_path: Path) -> None:
    root = tmp_path / "root"
    day = root / "sec_edgar" / "2000" / "01" / "03"
    day.mkdir(parents=True)
    (day / f"{DIGEST}.json").write_bytes(b"tampered")
    with pytest.raises(RawStoreError, match="does not match"):
        RawStore(root).save(DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json")


def test_new_files_and_directories_are_private(tmp_path: Path) -> None:
    root = tmp_path / "root"
    record = RawStore(root).save(
        DataSource.SEC_EDGAR, PAYLOAD, fetched_at=FETCHED, extension="json"
    )
    assert stat.S_IMODE((root / record.relative_path).stat().st_mode) == 0o600
    assert stat.S_IMODE((root / "sec_edgar").stat().st_mode) & 0o077 == 0


@pytest.mark.parametrize("missing", ["dir_fd", "O_NOFOLLOW", "O_DIRECTORY"])
def test_fails_closed_without_descriptor_relative_support(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, missing: str
) -> None:
    if missing == "dir_fd":
        monkeypatch.setattr(os, "supports_dir_fd", set())
    else:
        monkeypatch.delattr(os, missing)
    with pytest.raises(RawStoreError, match="cannot guarantee path safety"):
        RawStore(tmp_path)
