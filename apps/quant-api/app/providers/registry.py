"""Registry of known data providers.

No provider is implemented yet and none is assumed to be available. The registry
only reports which providers are configured, so the UI can show an honest status.
Norges Bank (stored as `fx_provider`, D-036) needs no key and is always configured.
"""

from __future__ import annotations

from app.core.config import Settings
from app.models.market import DataSource
from app.providers.base import ProviderCapability, ProviderStatus

_C = ProviderCapability


def provider_statuses(settings: Settings) -> list[ProviderStatus]:
    """Return the status of every known provider. Never exposes secrets."""
    return [
        ProviderStatus(
            source=DataSource.FMP,
            display_name="Financial Modeling Prep",
            capabilities=[_C.DAILY_PRICES, _C.FUNDAMENTALS, _C.CORPORATE_ACTIONS],
            configured=settings.fmp_api_key is not None,
            implemented=False,
        ),
        ProviderStatus(
            source=DataSource.EODHD,
            display_name="EOD Historical Data",
            capabilities=[_C.DAILY_PRICES, _C.FUNDAMENTALS, _C.CORPORATE_ACTIONS, _C.FX_RATES],
            configured=settings.eodhd_api_key is not None,
            implemented=False,
        ),
        ProviderStatus(
            source=DataSource.SEC_EDGAR,
            display_name="SEC EDGAR",
            capabilities=[_C.FUNDAMENTALS],
            configured=bool(settings.sec_edgar_user_agent),
            implemented=False,
        ),
        ProviderStatus(
            source=DataSource.FX_PROVIDER,
            display_name="Norges Bank exchange rates",
            capabilities=[_C.FX_RATES],
            configured=True,
            implemented=False,
        ),
    ]
