from __future__ import annotations

from typing import List

from app.database.repository import BaseRepository, utcnow
from app.models.schemas import (
    ElectricityBillCreate,
    ElectricityBillOut,
    MaintenanceDueCreate,
    MaintenanceDueOut,
    TransactionCreate,
    TransactionOut,
    TransactionType,
    UserOut,
    UserRole,
)
from app.services.notification_service import NotificationService
from app.utils.exceptions import BadRequestError, ConflictError, ForbiddenError, NotFoundError
from app.utils.ids import generate_id


class BillingService:
    """Handles maintenance dues, electricity bills, payments & society ledger."""

    def __init__(self, repo: BaseRepository, notifications: NotificationService) -> None:
        self.repo = repo
        self.notifications = notifications

    # -------------------- MAINTENANCE DUES --------------------

    def list_maintenance_dues(self, actor: UserOut) -> List[MaintenanceDueOut]:
        items = self.repo.list_by_society("maintenance_dues", actor.societyId)
        if actor.role == UserRole.RESIDENT:
            items = [d for d in items if d.get("flatNumber") == actor.flatNumber]
        dues = [MaintenanceDueOut(**d) for d in items]
        dues.sort(key=lambda d: d.dueDate, reverse=True)
        return dues

    def create_maintenance_due(
        self, actor: UserOut, payload: MaintenanceDueCreate
    ) -> MaintenanceDueOut:
        did = generate_id("due")
        flat = payload.flatNumber.strip().upper()
        doc = {
            "id": did,
            "societyId": actor.societyId,
            "flatNumber": flat,
            "residentName": payload.residentName.strip(),
            "billingMonth": payload.billingMonth.strip(),
            "amount": float(payload.amount),
            "dueDate": payload.dueDate,
            "isPaid": False,
            "paidOn": None,
            "receiptNo": None,
        }
        self.repo.set_doc("maintenance_dues", did, doc)
        self.notifications.notify(
            society_id=actor.societyId,
            notif_type="maintenance",
            title=f"Maintenance Bill - {payload.billingMonth}",
            body=f"Flat {flat}: Rs. {payload.amount:.2f} maintenance due added.",
            target_flat_number=flat,
            reference_id=did,
        )
        return MaintenanceDueOut(**doc)

    def pay_maintenance_due(self, actor: UserOut, due_id: str) -> MaintenanceDueOut:
        due = self.repo.get_doc("maintenance_dues", due_id)
        if due is None:
            raise NotFoundError("Maintenance due record not found.")
        if due["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        if actor.role == UserRole.RESIDENT and due["flatNumber"] != actor.flatNumber:
            raise ForbiddenError("Residents can only pay maintenance dues for their own flat.")
        if due.get("isPaid"):
            raise ConflictError("Maintenance due is already marked paid.")

        now = utcnow()
        receipt = f"RCPT-{now.strftime('%y%m%d')}-{due_id[-4:].upper()}"
        updated = self.repo.update_doc(
            "maintenance_dues",
            due_id,
            {"isPaid": True, "paidOn": now, "receiptNo": receipt},
        )
        tx_id = generate_id("tx")
        self.repo.set_doc(
            "transactions",
            tx_id,
            {
                "id": tx_id,
                "societyId": actor.societyId,
                "title": f"Maintenance Paid - {due['flatNumber']}",
                "description": f"{due['billingMonth']} by {due['residentName']}",
                "category": "Maintenance",
                "amount": float(due["amount"]),
                "type": TransactionType.INCOME.value,
                "date": now,
                "referenceNo": receipt,
                "linkedDueId": due_id,
            },
        )
        return MaintenanceDueOut(**updated)

    def toggle_maintenance_status(self, actor: UserOut, due_id: str) -> MaintenanceDueOut:
        due = self.repo.get_doc("maintenance_dues", due_id)
        if due is None:
            raise NotFoundError("Maintenance due record not found.")
        if due["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")

        now = utcnow()
        mark_paid = not bool(due.get("isPaid"))
        receipt = f"RCPT-{now.strftime('%y%m%d')}-{due_id[-4:].upper()}" if mark_paid else None
        updated = self.repo.update_doc(
            "maintenance_dues",
            due_id,
            {
                "isPaid": mark_paid,
                "paidOn": now if mark_paid else None,
                "receiptNo": receipt,
            },
        )
        return MaintenanceDueOut(**updated)

    # -------------------- ELECTRICITY BILLS --------------------

    def list_electricity_bills(self, actor: UserOut) -> List[ElectricityBillOut]:
        items = self.repo.list_by_society("electricity_bills", actor.societyId)
        if actor.role == UserRole.RESIDENT:
            items = [b for b in items if b.get("flatNumber") == actor.flatNumber]
        bills = [ElectricityBillOut(**b) for b in items]
        bills.sort(key=lambda b: b.dueDate, reverse=True)
        return bills

    def create_electricity_bill(
        self, actor: UserOut, payload: ElectricityBillCreate
    ) -> ElectricityBillOut:
        if payload.currentReading < payload.previousReading:
            raise BadRequestError("Current meter reading cannot be less than previous reading.")
        units = round(payload.currentReading - payload.previousReading, 2)
        amount = round((units * payload.ratePerUnit) + payload.fixedCharges, 2)
        bid = generate_id("elec")
        flat = payload.flatNumber.strip().upper()
        doc = {
            "id": bid,
            "societyId": actor.societyId,
            "flatNumber": flat,
            "residentName": payload.residentName.strip(),
            "meterNumber": payload.meterNumber.strip(),
            "billingMonth": payload.billingMonth.strip(),
            "previousReading": payload.previousReading,
            "currentReading": payload.currentReading,
            "unitsConsumed": units,
            "ratePerUnit": payload.ratePerUnit,
            "fixedCharges": payload.fixedCharges,
            "amount": amount,
            "dueDate": payload.dueDate,
            "isPaid": False,
            "paidOn": None,
            "receiptNo": None,
        }
        self.repo.set_doc("electricity_bills", bid, doc)
        self.notifications.notify(
            society_id=actor.societyId,
            notif_type="electricity",
            title=f"Electricity Bill - {payload.billingMonth}",
            body=f"Flat {flat}: {units} kWh billed at Rs. {amount:.2f}.",
            target_flat_number=flat,
            reference_id=bid,
        )
        return ElectricityBillOut(**doc)

    def pay_electricity_bill(self, actor: UserOut, bill_id: str) -> ElectricityBillOut:
        bill = self.repo.get_doc("electricity_bills", bill_id)
        if bill is None:
            raise NotFoundError("Electricity bill not found.")
        if bill["societyId"] != actor.societyId:
            raise ForbiddenError("Cross-society access denied.")
        if actor.role == UserRole.RESIDENT and bill["flatNumber"] != actor.flatNumber:
            raise ForbiddenError("Residents can only pay electricity bills for their own flat.")
        if bill.get("isPaid"):
            raise ConflictError("Electricity bill is already paid.")

        now = utcnow()
        receipt = f"ELEC-{now.strftime('%y%m%d')}-{bill_id[-4:].upper()}"
        updated = self.repo.update_doc(
            "electricity_bills",
            bill_id,
            {"isPaid": True, "paidOn": now, "receiptNo": receipt},
        )
        tx_id = generate_id("tx")
        self.repo.set_doc(
            "transactions",
            tx_id,
            {
                "id": tx_id,
                "societyId": actor.societyId,
                "title": f"Electricity Bill Paid - {bill['flatNumber']}",
                "description": f"{bill['billingMonth']} ({bill['unitsConsumed']} units)",
                "category": "Electricity",
                "amount": float(bill["amount"]),
                "type": TransactionType.INCOME.value,
                "date": now,
                "referenceNo": receipt,
                "linkedElectricityBillId": bill_id,
            },
        )
        return ElectricityBillOut(**updated)

    # -------------------- SOCIETY LEDGER TRANSACTIONS --------------------

    def list_transactions(self, actor: UserOut) -> List[TransactionOut]:
        items = [TransactionOut(**t) for t in self.repo.list_by_society("transactions", actor.societyId)]
        items.sort(key=lambda t: t.date, reverse=True)
        return items

    def add_transaction(self, actor: UserOut, payload: TransactionCreate) -> TransactionOut:
        tid = generate_id("tx")
        now = utcnow()
        doc = {
            "id": tid,
            "societyId": actor.societyId,
            "title": payload.title.strip(),
            "description": payload.description.strip(),
            "category": payload.category.strip(),
            "amount": float(payload.amount),
            "type": payload.type.value,
            "date": now,
            "referenceNo": f"REF-{tid[-6:].upper()}",
            "recordedByUserId": actor.id,
        }
        self.repo.set_doc("transactions", tid, doc)
        return TransactionOut(**doc)
