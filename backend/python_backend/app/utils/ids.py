from __future__ import annotations

import re
import secrets
import uuid
from typing import Iterable, List


def normalize_email(email: str) -> str:
    return email.strip().lower()


def normalize_phone(phone: str) -> str:
    digits = re.sub(r"\D", "", phone)
    if len(digits) > 10:
        return digits[-10:]
    return digits


def generate_id(prefix: str) -> str:
    return f"{prefix}_{uuid.uuid4().hex[:12]}"


def generate_unique_society_id(society_name: str, existing_ids: Iterable[str]) -> str:
    """
    Generate a readable uppercase Society ID from the society name initials
    (e.g., 'Azure Heights CHS' -> 'AHC001'), guaranteeing uniqueness.
    """
    existing = {s.upper() for s in existing_ids}
    words = [w for w in re.split(r"[^A-Za-z0-9]+", society_name.strip()) if w]
    initials = "".join(w[0].upper() for w in words[:4])
    if len(initials) < 2:
        cleaned = re.sub(r"[^A-Za-z0-9]", "", society_name.upper())
        initials = (cleaned[:3] or "SOC").ljust(3, "X")

    num = 1
    while True:
        candidate = f"{initials}{num:03d}"
        if candidate not in existing:
            return candidate
        num += 1


def generate_wings(building_count: int | None) -> List[str]:
    if not building_count or building_count <= 0:
        return []
    count = min(building_count, 26)
    return [f"Wing {chr(65 + i)}" for i in range(count)]


def generate_resident_code(
    society_id: str,
    flat_number: str,
    existing_codes: Iterable[str] = (),
) -> str:
    """Generate a unique uppercase Resident Code (e.g. RES-AHC001-A101)."""
    existing = {c.strip().upper() for c in existing_codes if c}
    clean_soc = re.sub(r"[^A-Za-z0-9]", "", society_id.upper()) or "SOC"
    clean_flat = re.sub(r"[^A-Za-z0-9]", "", flat_number.upper()) or "RES"
    base = f"RES-{clean_soc}-{clean_flat}"
    if base not in existing:
        return base
    seq = 2
    while True:
        candidate = f"{base}-{seq}"
        if candidate not in existing:
            return candidate
        seq += 1


def generate_committee_invite_code(society_id: str) -> str:
    """Generate a committee invitation code prefixed by society initials."""
    chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    prefix = re.sub(r"[^A-Z0-9]", "", society_id.upper())[:4] or "SOC"
    suffix = "".join(secrets.choice(chars) for _ in range(4))
    return f"{prefix}-CMT-{suffix}"
