from __future__ import annotations

from typing import List

from fastapi import APIRouter, Depends, Request

from app.models.schemas import (
    ElectricityBillCreate,
    ElectricityBillOut,
    MaintenanceDueCreate,
    MaintenanceDueOut,
    TransactionCreate,
    TransactionOut,
    UserOut,
)
from app.services.billing_service import BillingService
from app.utils.auth_deps import get_approved_user, require_committee

router = APIRouter(prefix="/api/v1/billing", tags=["Maintenance, Electricity & Ledger"])


def _billing_service(request: Request) -> BillingService:
    return request.app.state.billing_service


@router.get("/maintenance", response_model=List[MaintenanceDueOut])
def list_maintenance_dues(
    actor: UserOut = Depends(get_approved_user),
    service: BillingService = Depends(_billing_service),
) -> List[MaintenanceDueOut]:
    return service.list_maintenance_dues(actor)


@router.post("/maintenance", response_model=MaintenanceDueOut, status_code=201)
def create_maintenance_due(
    payload: MaintenanceDueCreate,
    actor: UserOut = Depends(require_committee()),
    service: BillingService = Depends(_billing_service),
) -> MaintenanceDueOut:
    return service.create_maintenance_due(actor, payload)


@router.post("/maintenance/{due_id}/pay", response_model=MaintenanceDueOut)
def pay_maintenance_due(
    due_id: str,
    actor: UserOut = Depends(get_approved_user),
    service: BillingService = Depends(_billing_service),
) -> MaintenanceDueOut:
    return service.pay_maintenance_due(actor, due_id)


@router.patch("/maintenance/{due_id}/toggle", response_model=MaintenanceDueOut)
def toggle_maintenance_due(
    due_id: str,
    actor: UserOut = Depends(require_committee()),
    service: BillingService = Depends(_billing_service),
) -> MaintenanceDueOut:
    return service.toggle_maintenance_status(actor, due_id)


@router.get("/electricity", response_model=List[ElectricityBillOut])
def list_electricity_bills(
    actor: UserOut = Depends(get_approved_user),
    service: BillingService = Depends(_billing_service),
) -> List[ElectricityBillOut]:
    return service.list_electricity_bills(actor)


@router.post("/electricity", response_model=ElectricityBillOut, status_code=201)
def create_electricity_bill(
    payload: ElectricityBillCreate,
    actor: UserOut = Depends(require_committee()),
    service: BillingService = Depends(_billing_service),
) -> ElectricityBillOut:
    return service.create_electricity_bill(actor, payload)


@router.post("/electricity/{bill_id}/pay", response_model=ElectricityBillOut)
def pay_electricity_bill(
    bill_id: str,
    actor: UserOut = Depends(get_approved_user),
    service: BillingService = Depends(_billing_service),
) -> ElectricityBillOut:
    return service.pay_electricity_bill(actor, bill_id)


@router.get("/transactions", response_model=List[TransactionOut])
def list_transactions(
    actor: UserOut = Depends(get_approved_user),
    service: BillingService = Depends(_billing_service),
) -> List[TransactionOut]:
    return service.list_transactions(actor)


@router.post("/transactions", response_model=TransactionOut, status_code=201)
def add_transaction(
    payload: TransactionCreate,
    actor: UserOut = Depends(require_committee()),
    service: BillingService = Depends(_billing_service),
) -> TransactionOut:
    return service.add_transaction(actor, payload)
