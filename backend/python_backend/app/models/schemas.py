from __future__ import annotations

from datetime import datetime
from enum import Enum
from typing import Any, Dict, List, Optional

from pydantic import BaseModel, EmailStr, Field


# ---------------------------------------------------------------------------
# Enums aligned with Flutter AppConstants
# ---------------------------------------------------------------------------


class UserRole(str, Enum):
    RESIDENT = "resident"
    COMMITTEE = "committee"


class ApprovalStatus(str, Enum):
    PENDING = "pending"
    APPROVED = "approved"
    REJECTED = "rejected"


class CommitteeDesignation(str, Enum):
    CHAIRMAN = "Chairman"
    VICE_CHAIRMAN = "Vice Chairman"
    SECRETARY = "Secretary"
    TREASURER = "Treasurer"
    COMMITTEE_MEMBER = "Committee Member"


ALLOWED_COMMITTEE_DESIGNATIONS = tuple(d.value for d in CommitteeDesignation)


def normalize_committee_designation(raw: Optional[str]) -> str:
    cleaned = (raw or "").strip()
    if not cleaned:
        return CommitteeDesignation.COMMITTEE_MEMBER.value
    lookup = {d.value.lower(): d.value for d in CommitteeDesignation}
    matched = lookup.get(cleaned.lower())
    if matched is None:
        allowed = ", ".join(ALLOWED_COMMITTEE_DESIGNATIONS)
        raise ValueError(f"Invalid committee designation '{cleaned}'. Allowed values: {allowed}.")
    return matched


class OwnershipStatus(str, Enum):
    OWNER = "owner"
    TENANT = "tenant"


class DocumentType(str, Enum):
    MOM = "mom"
    AGM = "agm"
    EVENT_LETTER = "eventLetter"
    CIRCULAR = "circular"


class ComplaintPriority(str, Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"


class ComplaintStatus(str, Enum):
    PENDING = "pending"
    IN_PROGRESS = "inProgress"
    RESOLVED = "resolved"


class ComplaintCategory(str, Enum):
    PLUMBING = "plumbing"
    ELECTRICAL = "electrical"
    SECURITY = "security"
    HOUSEKEEPING = "housekeeping"
    PARKING = "parking"
    LIFT = "lift"
    NOISE = "noise"
    OTHER = "other"


class TransactionType(str, Enum):
    INCOME = "income"
    EXPENSE = "expense"


class ParkingStatus(str, Enum):
    OCCUPIED = "occupied"
    VACANT = "vacant"
    VISITOR = "visitor"


class VehicleType(str, Enum):
    FOUR_WHEELER = "fourWheeler"
    TWO_WHEELER = "twoWheeler"
    EV = "ev"


class ListingType(str, Enum):
    SALE = "sale"
    RENT = "rent"


class StaffRole(str, Enum):
    SECURITY_GUARD = "securityGuard"
    SUPERVISOR = "supervisor"
    HOUSEKEEPING = "housekeeping"
    ELECTRICIAN = "electrician"
    PLUMBER = "plumber"
    GARDENER = "gardener"


# ---------------------------------------------------------------------------
# Auth & Society Models
# ---------------------------------------------------------------------------


class SocietyOut(BaseModel):
    id: str
    name: str
    address: Optional[str] = None
    regNo: Optional[str] = None
    buildingCount: Optional[int] = None
    wings: List[str] = Field(default_factory=list)
    committeeInviteCode: str = ""
    openingBalance: float = 0.0
    baseFlats: int = 0
    baseResidents: int = 0
    buildingAdminId: str = ""
    createdByUserId: str
    createdAt: datetime

    def model_post_init(self, __context: Any) -> None:
        if not self.buildingAdminId:
            self.buildingAdminId = self.createdByUserId


class SocietyPublicOut(BaseModel):
    id: str
    name: str
    address: Optional[str] = None
    wings: List[str] = Field(default_factory=list)


class UserOut(BaseModel):
    id: str
    societyId: str
    name: str
    email: str
    phone: str
    flatNumber: str
    wing: str
    role: UserRole
    approvalStatus: ApprovalStatus
    ownershipStatus: Optional[OwnershipStatus] = None
    designation: Optional[str] = None
    residentCode: Optional[str] = None
    requestedPosition: Optional[str] = None
    isSocietyAdmin: bool = False
    canVerifyResidents: bool = False
    canManageCommittee: bool = False
    preferredLanguage: str = "english"
    reviewedBy: Optional[str] = None
    reviewedAt: Optional[datetime] = None
    createdAt: datetime
    updatedAt: datetime


class InitialCommitteeMemberInput(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    email: EmailStr
    phone: str = Field(..., min_length=7, max_length=20)
    designation: str = Field(default=CommitteeDesignation.COMMITTEE_MEMBER.value, max_length=80)
    flatNumber: Optional[str] = None
    wing: Optional[str] = None
    password: str = Field(..., min_length=6, max_length=128)


class SocietyRegisterRequest(BaseModel):
    societyName: str = Field(..., min_length=2, max_length=150)
    address: Optional[str] = Field(default=None, max_length=300)
    regNo: Optional[str] = Field(default=None, max_length=100)
    buildingCount: Optional[int] = Field(default=None, ge=1, le=26)
    adminName: str = Field(..., min_length=2, max_length=120)
    adminEmail: EmailStr
    adminPhone: str = Field(..., min_length=7, max_length=20)
    designation: str = Field(default="Building Admin", max_length=80)
    wing: Optional[str] = None
    flatNumber: Optional[str] = None
    password: str = Field(..., min_length=6, max_length=128)
    committeeMembers: List[InitialCommitteeMemberInput] = Field(default_factory=list)


class ResidentRegisterRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    email: EmailStr
    phone: str = Field(..., min_length=7, max_length=20)
    societyId: str = Field(..., min_length=3, max_length=32)
    wing: Optional[str] = None
    flatNumber: str = Field(..., min_length=1, max_length=30)
    residentCode: Optional[str] = Field(default=None, max_length=40)
    ownershipStatus: OwnershipStatus = OwnershipStatus.OWNER
    password: str = Field(..., min_length=6, max_length=128)


class VerifyInviteRequest(BaseModel):
    societyId: str = Field(..., min_length=3, max_length=32)
    inviteCode: str = Field(..., min_length=3, max_length=32)


class CommitteeApplicantRegisterRequest(BaseModel):
    societyId: str = Field(..., min_length=3, max_length=32)
    inviteCode: str = Field(..., min_length=3, max_length=32)
    name: str = Field(..., min_length=2, max_length=120)
    email: EmailStr
    phone: str = Field(..., min_length=7, max_length=20)
    flatNumber: str = Field(..., min_length=1, max_length=30)
    wing: Optional[str] = None
    requestedPosition: str = Field(default="Committee Member", max_length=80)
    password: str = Field(..., min_length=6, max_length=128)


class CommitteeApplicantReviewRequest(BaseModel):
    approve: bool
    assignedDesignation: Optional[str] = None
    canVerifyResidents: bool = True
    canManageCommittee: bool = False


class RegisterSocietyResponse(BaseModel):
    society: SocietyOut
    admin: UserOut
    committeeMembers: List[UserOut] = Field(default_factory=list)
    firebaseUid: str
    customToken: Optional[str] = None
    accessToken: Optional[str] = None


class RegisterResidentResponse(BaseModel):
    user: UserOut
    society: SocietyPublicOut
    firebaseUid: str
    message: str


class ApprovalRequestOut(BaseModel):
    id: str
    societyId: str
    requestType: str  # resident | committee
    userId: str
    userName: str
    email: str
    phone: str
    wing: str
    flatNumber: str
    residentCode: Optional[str] = None
    designation: Optional[str] = None
    status: ApprovalStatus
    reviewedBy: Optional[str] = None
    reviewedAt: Optional[datetime] = None
    createdAt: datetime
    updatedAt: datetime


class ResidentCodeLoginRequest(BaseModel):
    residentCode: str = Field(..., min_length=3, max_length=64)


class ResidentCodeLoginResponse(BaseModel):
    status: str  # authenticated | pendingApproval | rejected
    user: UserOut
    society: SocietyOut
    approvalRequest: Optional[ApprovalRequestOut] = None
    accessToken: Optional[str] = None
    message: str


class LocalLoginRequest(BaseModel):
    identifier: str = Field(..., min_length=3, max_length=150)
    password: str = Field(..., min_length=1, max_length=128)


class SessionSyncResponse(BaseModel):
    status: str  # authenticated | pendingApproval | rejected
    user: Optional[UserOut] = None
    society: Optional[SocietyOut] = None
    accessToken: Optional[str] = None
    message: Optional[str] = None


class ProfileUpdateRequest(BaseModel):
    name: Optional[str] = Field(default=None, min_length=2, max_length=120)
    phone: Optional[str] = Field(default=None, min_length=7, max_length=20)
    preferredLanguage: Optional[str] = Field(default=None, max_length=32)
    fcmToken: Optional[str] = Field(default=None, max_length=512)


class ResidentReviewRequest(BaseModel):
    approve: bool


class AddCommitteeMemberRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    email: EmailStr
    phone: str = Field(..., min_length=7, max_length=20)
    designation: str = Field(default="Committee Member", max_length=80)
    flatNumber: Optional[str] = None
    wing: Optional[str] = None
    password: str = Field(..., min_length=6, max_length=128)
    canVerifyResidents: bool = True
    canManageCommittee: bool = False


class PromoteResidentRequest(BaseModel):
    designation: str = Field(default="Committee Member", max_length=80)
    canVerifyResidents: bool = True
    canManageCommittee: bool = False


class UpdateCommitteePermissionsRequest(BaseModel):
    canVerifyResidents: bool
    canManageCommittee: bool


# ---------------------------------------------------------------------------
# Buildings & Flats
# ---------------------------------------------------------------------------


class BuildingFlatCreate(BaseModel):
    wing: str = Field(..., min_length=1, max_length=50)
    flatNumber: str = Field(..., min_length=1, max_length=30)
    floor: int = Field(default=1, ge=0, le=200)
    bhk: str = Field(default="2 BHK", max_length=30)
    areaSqFt: int = Field(default=950, ge=100, le=20000)
    occupancyStatus: str = Field(default="owner_occupied")


class BuildingFlatOut(BuildingFlatCreate):
    id: str
    societyId: str
    residentUserIds: List[str] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# Announcements
# ---------------------------------------------------------------------------


class AnnouncementCreate(BaseModel):
    title: str = Field(..., min_length=2, max_length=200)
    message: str = Field(..., min_length=2, max_length=5000)
    category: str = Field(default="General", max_length=60)
    audience: str = Field(default="All Residents", max_length=80)
    isPinned: bool = False


class AnnouncementUpdate(BaseModel):
    title: Optional[str] = Field(default=None, min_length=2, max_length=200)
    message: Optional[str] = Field(default=None, min_length=2, max_length=5000)
    category: Optional[str] = Field(default=None, max_length=60)
    audience: Optional[str] = Field(default=None, max_length=80)
    isPinned: Optional[bool] = None


class AnnouncementOut(BaseModel):
    id: str
    societyId: str
    title: str
    message: str
    category: str
    authorId: str
    authorName: str
    audience: str
    isPinned: bool
    createdAt: datetime
    updatedAt: datetime


# ---------------------------------------------------------------------------
# Complaints & ML Classification
# ---------------------------------------------------------------------------


class ComplaintCreate(BaseModel):
    title: str = Field(..., min_length=3, max_length=200)
    description: str = Field(..., min_length=5, max_length=5000)
    category: Optional[ComplaintCategory] = None
    priority: Optional[ComplaintPriority] = None
    attachmentUrls: List[str] = Field(default_factory=list)
    useAiSuggestion: bool = True


class ComplaintUpdate(BaseModel):
    status: Optional[ComplaintStatus] = None
    priority: Optional[ComplaintPriority] = None
    category: Optional[ComplaintCategory] = None
    assignedTo: Optional[str] = Field(default=None, max_length=120)
    committeeRemark: Optional[str] = Field(default=None, max_length=2000)


class ComplaintOut(BaseModel):
    id: str
    societyId: str
    title: str
    description: str
    category: ComplaintCategory
    predictedCategory: Optional[ComplaintCategory] = None
    predictionConfidence: Optional[float] = None
    committeeCorrectedCategory: Optional[ComplaintCategory] = None
    priority: ComplaintPriority
    predictedPriority: Optional[ComplaintPriority] = None
    status: ComplaintStatus
    flatNumber: str
    residentName: str
    createdByUserId: str
    attachmentUrls: List[str] = Field(default_factory=list)
    assignedTo: Optional[str] = None
    committeeRemark: Optional[str] = None
    statusHistory: List[Dict[str, Any]] = Field(default_factory=list)
    createdAt: datetime
    updatedAt: datetime


# ---------------------------------------------------------------------------
# Billing: Maintenance Dues, Electricity Bills & Society Transactions
# ---------------------------------------------------------------------------


class MaintenanceDueCreate(BaseModel):
    flatNumber: str = Field(..., min_length=1, max_length=30)
    residentName: str = Field(..., min_length=1, max_length=120)
    billingMonth: str = Field(..., min_length=3, max_length=50)
    amount: float = Field(..., gt=0)
    dueDate: datetime


class MaintenanceDueOut(BaseModel):
    id: str
    societyId: str
    flatNumber: str
    residentName: str
    billingMonth: str
    amount: float
    dueDate: datetime
    isPaid: bool = False
    paidOn: Optional[datetime] = None
    receiptNo: Optional[str] = None


class ElectricityBillCreate(BaseModel):
    flatNumber: str = Field(..., min_length=1, max_length=30)
    residentName: str = Field(..., min_length=1, max_length=120)
    meterNumber: str = Field(default="MTR-001", max_length=50)
    billingMonth: str = Field(..., min_length=3, max_length=50)
    previousReading: float = Field(..., ge=0)
    currentReading: float = Field(..., ge=0)
    ratePerUnit: float = Field(default=8.5, gt=0)
    fixedCharges: float = Field(default=150.0, ge=0)
    dueDate: datetime


class ElectricityBillOut(BaseModel):
    id: str
    societyId: str
    flatNumber: str
    residentName: str
    meterNumber: str
    billingMonth: str
    previousReading: float
    currentReading: float
    unitsConsumed: float
    ratePerUnit: float
    fixedCharges: float
    amount: float
    dueDate: datetime
    isPaid: bool = False
    paidOn: Optional[datetime] = None
    receiptNo: Optional[str] = None


class TransactionCreate(BaseModel):
    title: str = Field(..., min_length=2, max_length=200)
    description: str = Field(..., min_length=2, max_length=1000)
    category: str = Field(default="Maintenance", max_length=80)
    amount: float = Field(..., gt=0)
    type: TransactionType


class TransactionOut(BaseModel):
    id: str
    societyId: str
    title: str
    description: str
    category: str
    amount: float
    type: TransactionType
    date: datetime
    referenceNo: Optional[str] = None


# ---------------------------------------------------------------------------
# Community Chat & AI Chat
# ---------------------------------------------------------------------------


class CommunityMessageCreate(BaseModel):
    roomId: str = Field(default="general", min_length=1, max_length=60)
    text: str = Field(..., min_length=1, max_length=3000)
    attachmentUrls: List[str] = Field(default_factory=list)


class CommunityMessageOut(BaseModel):
    id: str
    societyId: str
    roomId: str
    senderId: str
    senderName: str
    senderRole: UserRole
    flatNumber: str
    text: str
    attachmentUrls: List[str] = Field(default_factory=list)
    createdAt: datetime


# ---------------------------------------------------------------------------
# Events, Meetings & Documents
# ---------------------------------------------------------------------------


class EventMeetingCreate(BaseModel):
    title: str = Field(..., min_length=2, max_length=200)
    description: str = Field(..., min_length=2, max_length=4000)
    eventType: str = Field(default="Committee Meeting", max_length=60)
    venue: str = Field(default="Society Clubhouse", max_length=200)
    scheduledAt: datetime
    agendaItems: List[str] = Field(default_factory=list)


class EventMinutesUpdate(BaseModel):
    minutesSummary: str = Field(..., min_length=5, max_length=10000)
    minutesDocumentId: Optional[str] = None
    minutesFileUrl: Optional[str] = None
    status: str = Field(default="completed", max_length=30)


class EventMeetingOut(BaseModel):
    id: str
    societyId: str
    title: str
    description: str
    eventType: str
    venue: str
    scheduledAt: datetime
    organizerId: str
    organizerName: str
    agendaItems: List[str] = Field(default_factory=list)
    minutesSummary: Optional[str] = None
    minutesDocumentId: Optional[str] = None
    minutesFileUrl: Optional[str] = None
    status: str = "scheduled"
    createdAt: datetime


class DocumentCreate(BaseModel):
    title: str = Field(..., min_length=2, max_length=200)
    type: DocumentType
    summary: str = Field(..., min_length=2, max_length=2000)
    content: str = Field(..., min_length=2, max_length=50000)
    fileName: str = Field(default="document.pdf", max_length=255)
    fileSize: str = Field(default="1.0 MB", max_length=40)
    storageUrl: Optional[str] = None
    tags: List[str] = Field(default_factory=list)


class DocumentOut(BaseModel):
    id: str
    societyId: str
    title: str
    type: DocumentType
    summary: str
    content: str
    fileName: str
    fileSize: str
    storageUrl: Optional[str] = None
    uploadedBy: str
    uploadedAt: datetime
    tags: List[str] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# Notifications
# ---------------------------------------------------------------------------


class NotificationCreate(BaseModel):
    title: str = Field(..., min_length=2, max_length=200)
    body: str = Field(..., min_length=2, max_length=2000)
    type: str = Field(default="announcement", max_length=40)
    targetUserId: Optional[str] = None
    targetFlatNumber: Optional[str] = None
    referenceId: Optional[str] = None


class NotificationOut(BaseModel):
    id: str
    societyId: str
    targetUserId: Optional[str] = None
    targetFlatNumber: Optional[str] = None
    type: str
    title: str
    body: str
    referenceId: Optional[str] = None
    isRead: bool = False
    readAt: Optional[datetime] = None
    createdAt: datetime


# ---------------------------------------------------------------------------
# Society Services: Domestic Workers, Parking, Properties/Tenants, Staff, Contacts
# ---------------------------------------------------------------------------


class ParkingSlotCreate(BaseModel):
    slotCode: str = Field(..., min_length=2, max_length=30)
    level: str = Field(..., min_length=1, max_length=50)
    vehicleType: VehicleType


class ParkingAllocateRequest(BaseModel):
    status: ParkingStatus
    flatNumber: Optional[str] = None
    ownerName: Optional[str] = None
    vehicleNumber: Optional[str] = None
    vehicleModel: Optional[str] = None


class ParkingSlotOut(BaseModel):
    id: str
    societyId: str
    slotCode: str
    level: str
    vehicleType: VehicleType
    status: ParkingStatus
    allocatedFlat: Optional[str] = None
    ownerName: Optional[str] = None
    vehicleNumber: Optional[str] = None
    vehicleModel: Optional[str] = None


class DomesticWorkerCreate(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    serviceType: str = Field(..., min_length=2, max_length=60)
    phone: str = Field(..., min_length=7, max_length=20)
    shiftTiming: str = Field(..., min_length=2, max_length=60)
    idProofType: str = Field(default="Aadhaar Verified", max_length=60)
    assignedFlats: Optional[List[str]] = None


class DomesticWorkerOut(BaseModel):
    id: str
    societyId: str
    name: str
    serviceType: str
    phone: str
    assignedFlats: List[str]
    passId: str
    shiftTiming: str
    isVerified: bool
    isInsidePremises: bool
    idProofType: str
    idProofUrl: Optional[str] = None
    logs: List[Dict[str, Any]] = Field(default_factory=list)


class PropertyListingCreate(BaseModel):
    flatNumber: str = Field(..., min_length=1, max_length=30)
    wing: str = Field(..., min_length=1, max_length=40)
    title: str = Field(..., min_length=3, max_length=200)
    type: ListingType
    bhk: str = Field(..., min_length=2, max_length=30)
    areaSqFt: int = Field(..., ge=100, le=50000)
    priceDisplay: str = Field(..., min_length=2, max_length=80)
    furnishing: str = Field(..., min_length=2, max_length=60)
    description: str = Field(..., min_length=5, max_length=3000)


class PropertyListingOut(BaseModel):
    id: str
    societyId: str
    flatNumber: str
    wing: str
    title: str
    type: ListingType
    bhk: str
    areaSqFt: int
    priceDisplay: str
    furnishing: str
    ownerUserId: str
    ownerName: str
    contactPhone: str
    description: str
    isApproved: bool
    isAvailable: bool
    postedAt: datetime


class RentalTenantCreate(BaseModel):
    flatNumber: str = Field(..., min_length=1, max_length=30)
    wing: str = Field(..., min_length=1, max_length=40)
    tenantName: str = Field(..., min_length=2, max_length=120)
    tenantPhone: str = Field(..., min_length=7, max_length=20)
    tenantEmail: Optional[EmailStr] = None
    leaseStart: datetime
    leaseEnd: datetime
    monthlyRent: float = Field(..., gt=0)
    securityDeposit: float = Field(default=0.0, ge=0)
    policeVerificationStatus: str = Field(default="pending", max_length=40)


class RentalTenantOut(RentalTenantCreate):
    id: str
    societyId: str
    ownerUserId: str
    isActive: bool = True
    createdAt: datetime


class StaffCreate(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    role: StaffRole
    shift: str = Field(..., min_length=2, max_length=60)
    gateOrZone: str = Field(..., min_length=2, max_length=80)
    phone: str = Field(..., min_length=7, max_length=20)


class StaffOut(BaseModel):
    id: str
    societyId: str
    name: str
    role: StaffRole
    shift: str
    gateOrZone: str
    phone: str
    isOnDuty: bool
    employeeCode: str
    joinedDate: datetime


class EmergencyContactCreate(BaseModel):
    title: str = Field(..., min_length=2, max_length=120)
    subtitle: str = Field(..., min_length=2, max_length=200)
    phone: str = Field(..., min_length=3, max_length=25)
    category: str = Field(..., min_length=2, max_length=60)
    isAvailable24x7: bool = True


class EmergencyContactOut(EmergencyContactCreate):
    id: str
    societyId: str


# ---------------------------------------------------------------------------
# AI/ML & NLP Schemas
# ---------------------------------------------------------------------------


class ComplaintClassifyRequest(BaseModel):
    title: str = Field(..., min_length=2, max_length=300)
    description: str = Field(default="", max_length=5000)


class ComplaintClassifyResponse(BaseModel):
    predictedCategory: ComplaintCategory
    standardCategory: str  # Plumbing, Electrical, Security, Cleaning, Maintenance, Other
    categoryConfidence: float
    predictedPriority: ComplaintPriority
    priorityConfidence: float
    modelNotice: str


class ComplaintFeedbackRequest(BaseModel):
    complaintId: str
    correctedCategory: ComplaintCategory
    correctedPriority: Optional[ComplaintPriority] = None


class ChatbotQueryRequest(BaseModel):
    message: str = Field(..., min_length=1, max_length=2000)
    language: str = Field(default="english", max_length=32)


class ChatbotQueryResponse(BaseModel):
    reply: str
    intent: str
    confidence: float
    suggestedActionLabel: Optional[str] = None
    suggestedRouteKey: Optional[str] = None
    preprocessedTokens: List[str] = Field(default_factory=list)


class DocumentSearchRequest(BaseModel):
    query: str = Field(default="", max_length=500)


class DocumentMatchOut(BaseModel):
    document: DocumentOut
    relevanceScore: float
    matchedSnippet: str
    matchedKeywords: List[str] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# Help & Support Issues and Voice Messages
# ---------------------------------------------------------------------------


class SupportIssueStatus(str, Enum):
    OPEN = "open"
    IN_PROGRESS = "inProgress"
    RESOLVED = "resolved"
    CLOSED = "closed"


class SupportIssueCreate(BaseModel):
    category: str = Field(default="General", min_length=2, max_length=60)
    subject: str = Field(..., min_length=3, max_length=200)
    description: str = Field(..., min_length=5, max_length=4000)
    priority: ComplaintPriority = ComplaintPriority.MEDIUM


class SupportIssueUpdate(BaseModel):
    status: SupportIssueStatus
    resolutionNote: Optional[str] = Field(default=None, max_length=2000)


class SupportIssueOut(BaseModel):
    id: str
    societyId: str
    userId: str
    userName: str
    flatNumber: str
    category: str
    subject: str
    description: str
    priority: ComplaintPriority
    status: SupportIssueStatus
    resolutionNote: Optional[str] = None
    resolvedById: Optional[str] = None
    createdAt: datetime
    updatedAt: datetime
    resolvedAt: Optional[datetime] = None


class VoiceMessageCreate(BaseModel):
    roomId: str = Field(default="general", min_length=1, max_length=80)
    recipientScope: str = Field(default="society", min_length=2, max_length=40)
    title: str = Field(default="Voice Note", min_length=1, max_length=200)
    transcript: str = Field(default="", max_length=4000)
    audioBase64: Optional[str] = None
    audioUrl: Optional[str] = Field(default=None, max_length=500)
    mimeType: str = Field(default="audio/m4a", min_length=3, max_length=80)
    durationSeconds: int = Field(default=0, ge=0, le=600)


class VoiceMessageOut(BaseModel):
    id: str
    societyId: str
    senderId: str
    senderName: str
    senderRole: UserRole
    flatNumber: str
    roomId: str
    recipientScope: str
    title: str
    transcript: str
    audioBase64: Optional[str] = None
    audioUrl: Optional[str] = None
    mimeType: str
    durationSeconds: int
    createdAt: datetime
