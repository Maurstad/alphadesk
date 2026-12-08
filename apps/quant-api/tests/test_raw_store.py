from __future__ import annotations

import hashlib
from datetime import UTC, datetime
from pathlib import Path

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
