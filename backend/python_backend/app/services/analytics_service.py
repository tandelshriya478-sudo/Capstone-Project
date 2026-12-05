from __future__ import annotations

from typing import Any, Dict

import numpy as np
import pandas as pd

from app.database.repository import BaseRepository


class SocietyAnalyticsService:
    """Processes complaint, billing, and ledger datasets using Pandas and NumPy."""

    def __init__(self, repo: BaseRepository) -> None:
        self.repo = repo

    def get_society_summary(self, society_id: str) -> Dict[str, Any]:
        complaints = self.repo.list_by_society("complaints", society_id)
        dues = self.repo.list_by_society("maintenance_dues", society_id)
        electricity = self.repo.list_by_society("electricity_bills", society_id)
        txs = self.repo.list_by_society("transactions", society_id)

        # Complaints aggregation with Pandas + NumPy
        if complaints:
            cdf = pd.DataFrame(complaints)
            by_cat = cdf["category"].value_counts().to_dict()
            by_prio = cdf["priority"].value_counts().to_dict()
            by_status = cdf["status"].value_counts().to_dict()
            resolved_count = int((cdf["status"] == "resolved").sum())
            resolution_rate = round(float(resolved_count / len(cdf) * 100.0), 2)

            cdf["created_dt"] = pd.to_datetime(cdf["createdAt"], errors="coerce", utc=True)
            cdf["updated_dt"] = pd.to_datetime(cdf["updatedAt"], errors="coerce", utc=True)
            resolved_mask = cdf["status"] == "resolved"
            deltas = (
                cdf.loc[resolved_mask, "updated_dt"] - cdf.loc[resolved_mask, "created_dt"]
            ).dt.total_seconds() / 3600.0
            avg_res_hours = (
                round(float(np.nanmean(deltas.to_numpy())), 2)
                if len(deltas.dropna()) > 0
                else None
            )
        else:
            by_cat, by_prio, by_status = {}, {}, {}
            resolution_rate = 0.0
            avg_res_hours = None

        # Maintenance billing analysis
        if dues:
            ddf = pd.DataFrame(dues)
            amounts = ddf["amount"].astype(float).to_numpy()
            paid_mask = ddf["isPaid"].astype(bool).to_numpy()
            total_maint = float(np.sum(amounts))
            collected_maint = float(np.sum(amounts[paid_mask]))
            pending_maint = float(np.sum(amounts[~paid_mask]))
            collection_rate = (
                round(collected_maint / total_maint * 100.0, 2) if total_maint > 0 else 0.0
            )
        else:
            total_maint = collected_maint = pending_maint = collection_rate = 0.0

        # Electricity usage statistics
        if electricity:
            edf = pd.DataFrame(electricity)
            units = edf["unitsConsumed"].astype(float).to_numpy()
            elec_amounts = edf["amount"].astype(float).to_numpy()
            elec_stats = {
                "totalBills": int(len(edf)),
                "totalUnitsConsumed": round(float(np.sum(units)), 2),
                "meanUnitsPerBill": round(float(np.mean(units)), 2),
                "totalBilledAmount": round(float(np.sum(elec_amounts)), 2),
            }
        else:
            elec_stats = {
                "totalBills": 0,
                "totalUnitsConsumed": 0.0,
                "meanUnitsPerBill": 0.0,
                "totalBilledAmount": 0.0,
            }

        # Transactions cashflow
        if txs:
            tdf = pd.DataFrame(txs)
            t_amt = tdf["amount"].astype(float).to_numpy()
            inc_mask = (tdf["type"] == "income").to_numpy()
            total_income = float(np.sum(t_amt[inc_mask]))
            total_expense = float(np.sum(t_amt[~inc_mask]))
        else:
            total_income = total_expense = 0.0

        return {
            "societyId": society_id,
            "complaints": {
                "total": len(complaints),
                "byCategory": {str(k): int(v) for k, v in by_cat.items()},
                "byPriority": {str(k): int(v) for k, v in by_prio.items()},
                "byStatus": {str(k): int(v) for k, v in by_status.items()},
                "resolutionRatePercent": resolution_rate,
                "avgResolutionHours": avg_res_hours,
            },
            "maintenance": {
                "totalBilled": round(total_maint, 2),
                "collected": round(collected_maint, 2),
                "pending": round(pending_maint, 2),
                "collectionRatePercent": collection_rate,
            },
            "electricity": elec_stats,
            "ledger": {
                "totalIncome": round(total_income, 2),
                "totalExpense": round(total_expense, 2),
                "netCashflow": round(total_income - total_expense, 2),
            },
        }
