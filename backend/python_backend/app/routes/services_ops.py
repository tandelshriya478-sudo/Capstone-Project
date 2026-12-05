from __future__ import annotations

from typing import List

from fastapi import APIRouter, Depends, Request

from app.models.schemas import (
    DomesticWorkerCreate,
    DomesticWorkerOut,
    EmergencyContactCreate,
    EmergencyContactOut,
    ParkingAllocateRequest,
    ParkingSlotCreate,
    ParkingSlotOut,
    PropertyListingCreate,
    PropertyListingOut,
    RentalTenantCreate,
    RentalTenantOut,
    StaffCreate,
    StaffOut,
    UserOut,
)
from app.services.society_service import SocietyOperationsService
from app.utils.auth_deps import get_approved_user, require_committee

router = APIRouter(prefix="/api/v1/services", tags=["Society Operations & Services"])


def _ops_service(request: Request) -> SocietyOperationsService:
    return request.app.state.ops_service


# -------------------- PARKING --------------------


@router.get("/parking", response_model=List[ParkingSlotOut])
def list_parking(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[ParkingSlotOut]:
    return ops.list_parking_slots(actor)


@router.post("/parking", response_model=ParkingSlotOut, status_code=201)
def create_parking_slot(
    payload: ParkingSlotCreate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> ParkingSlotOut:
    return ops.create_parking_slot(actor, payload)


@router.patch("/parking/{slot_id}/allocate", response_model=ParkingSlotOut)
def allocate_parking(
    slot_id: str,
    payload: ParkingAllocateRequest,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> ParkingSlotOut:
    return ops.allocate_parking_slot(actor, slot_id, payload)


# -------------------- DOMESTIC WORKERS --------------------


@router.get("/workers", response_model=List[DomesticWorkerOut])
def list_workers(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[DomesticWorkerOut]:
    return ops.list_domestic_workers(actor)


@router.post("/workers", response_model=DomesticWorkerOut, status_code=201)
def register_worker(
    payload: DomesticWorkerCreate,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> DomesticWorkerOut:
    return ops.register_domestic_worker(actor, payload)


@router.patch("/workers/{worker_id}/verify", response_model=DomesticWorkerOut)
def verify_worker(
    worker_id: str,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> DomesticWorkerOut:
    return ops.toggle_worker_verification(actor, worker_id)


@router.post("/workers/{worker_id}/attendance", response_model=DomesticWorkerOut)
def toggle_worker_checkin(
    worker_id: str,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> DomesticWorkerOut:
    return ops.toggle_worker_checkin(actor, worker_id)


@router.delete("/workers/{worker_id}", status_code=204)
def delete_worker(
    worker_id: str,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> None:
    ops.delete_domestic_worker(actor, worker_id)


# -------------------- PROPERTIES & RENTALS / TENANTS --------------------


@router.get("/properties", response_model=List[PropertyListingOut])
def list_properties(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[PropertyListingOut]:
    return ops.list_properties(actor)


@router.post("/properties", response_model=PropertyListingOut, status_code=201)
def create_property(
    payload: PropertyListingCreate,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> PropertyListingOut:
    return ops.create_property(actor, payload)


@router.patch("/properties/{listing_id}/approve", response_model=PropertyListingOut)
def toggle_property_approval(
    listing_id: str,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> PropertyListingOut:
    return ops.toggle_property_approval(actor, listing_id)


@router.patch("/properties/{listing_id}/availability", response_model=PropertyListingOut)
def toggle_property_availability(
    listing_id: str,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> PropertyListingOut:
    return ops.toggle_property_availability(actor, listing_id)


@router.delete("/properties/{listing_id}", status_code=204)
def delete_property(
    listing_id: str,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> None:
    ops.delete_property(actor, listing_id)


@router.get("/tenants", response_model=List[RentalTenantOut])
def list_tenants(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[RentalTenantOut]:
    return ops.list_rental_tenants(actor)


@router.post("/tenants", response_model=RentalTenantOut, status_code=201)
def create_tenant(
    payload: RentalTenantCreate,
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> RentalTenantOut:
    return ops.create_rental_tenant(actor, payload)


# -------------------- STAFF & EMERGENCY CONTACTS --------------------


@router.get("/staff", response_model=List[StaffOut])
def list_staff(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[StaffOut]:
    return ops.list_staff(actor)


@router.post("/staff", response_model=StaffOut, status_code=201)
def add_staff(
    payload: StaffCreate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> StaffOut:
    return ops.add_staff(actor, payload)


@router.patch("/staff/{staff_id}/duty", response_model=StaffOut)
def toggle_staff_duty(
    staff_id: str,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> StaffOut:
    return ops.toggle_staff_duty(actor, staff_id)


@router.delete("/staff/{staff_id}", status_code=204)
def delete_staff(
    staff_id: str,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> None:
    ops.delete_staff(actor, staff_id)


@router.get("/emergency-contacts", response_model=List[EmergencyContactOut])
def list_emergency_contacts(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[EmergencyContactOut]:
    return ops.list_emergency_contacts(actor)


@router.post("/emergency-contacts", response_model=EmergencyContactOut, status_code=201)
def add_emergency_contact(
    payload: EmergencyContactCreate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> EmergencyContactOut:
    return ops.add_emergency_contact(actor, payload)


@router.delete("/emergency-contacts/{contact_id}", status_code=204)
def delete_emergency_contact(
    contact_id: str,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> None:
    ops.delete_emergency_contact(actor, contact_id)
