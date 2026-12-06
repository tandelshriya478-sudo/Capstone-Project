# Cloud Firestore & Storage Database Schema (`SocietyAI`)

All domain documents store an indexed **`societyId`** foreign key referencing `societies/{societyId}`. Both Firebase Security Rules and FastAPI route dependencies enforce strict tenant isolation by `societyId` alongside Role-Based Access Control (`resident` vs `committee`).

---

## Core Collections

### 1. `societies/{societyId}`
- `id` (`string`, PK — e.g., `AHCHS001`, generated deterministically/uniquely on registration)
- `name` (`string`)
- `address` (`string | null`)
- `regNo` (`string | null`)
- `buildingCount` (`int | null`)
- `wings` (`string[]` — e.g., `["Wing A", "Wing B"]`)
- `openingBalance` (`number`)
- `baseFlats` (`int`)
- `baseResidents` (`int`)
- `buildingAdminId` (`string` -> `users/{uid}`, Building Admin Firebase UID)
- `createdByUserId` (`string` -> `users/{uid}`)
- `createdAt` (`timestamp / ISO-8601`)

### 2. `users/{uid}` (Residents, Pending/Approved Committee Members & Building Admin)
- `id` (`string`, matches Firebase Auth UID)
- `societyId` (`string` -> `societies/{societyId}`)
- `name` (`string`)
- `email` (`string`, normalized lowercase)
- `phone` (`string`)
- `wing` (`string`)
- `flatNumber` (`string`)
- `role` (`"resident" | "committee"`)
- `approvalStatus` (`"pending" | "approved" | "rejected"`)
- `designation` (`string | null` — `"Chairman" | "Vice Chairman" | "Secretary" | "Treasurer" | "Committee Member"` or `"Building Admin"`)
- `residentCode` (`string | null` — unique Resident Code for resident code login)
- `isSocietyAdmin` (`bool` — `true` only for the building's `buildingAdminId`)
- `canVerifyResidents` (`bool` — automatically `true` once committee member is approved)
- `canManageCommittee` (`bool` — `true` only for Building Admin)
- `preferredLanguage` (`string`, default `"english"`)
- `fcmTokens` (`string[]` — optional device push tokens)
- `reviewedBy` (`string | null`)
- `reviewedAt` (`timestamp | null`)
- `createdAt` (`timestamp`)
- `updatedAt` (`timestamp`)

### 2b. `approval_requests/{requestId}`
- `id` (`string`, e.g. `req_{uid}`)
- `societyId` (`string` -> `societies/{societyId}`)
- `requestType` (`"resident" | "committee"`)
- `userId` (`string` -> `users/{uid}`)
- `userName`, `email`, `phone`, `wing`, `flatNumber`
- `residentCode` (`string | null`), `designation` (`string | null`)
- `status` (`"pending" | "approved" | "rejected"`)
- `reviewedBy` (`string | null`), `reviewedAt` (`timestamp | null`)
- `createdAt`, `updatedAt`

### 3. `buildings_flats/{flatId}`
- `id` (`string`)
- `societyId` (`string` -> `societies/{societyId}`)
- `wing` (`string`)
- `flatNumber` (`string`)
- `floor` (`int`)
- `bhk` (`string`)
- `areaSqFt` (`int`)
- `occupancyStatus` (`"owner_occupied" | "tenanted" | "vacant"`)
- `residentUserIds` (`string[]`)

### 4. `announcements/{announcementId}`
- `id`, `societyId`
- `title`, `message`, `category` (`"Meeting" | "Maintenance" | "Event" | "Security" | "General"`)
- `authorId` (`string` -> `users/{uid}`), `authorName` (`string`)
- `audience` (`string`, e.g., `"All Residents"`)
- `isPinned` (`bool`)
- `createdAt`, `updatedAt`

### 5. `complaints/{complaintId}` (e.g., `CMP-1043`)
- `id`, `societyId`
- `title`, `description`
- `category` (`"plumbing" | "electrical" | "security" | "housekeeping" | "parking" | "lift" | "noise" | "other"`)
- `predictedCategory` (`string | null` — Scikit-learn suggestion)
- `predictionConfidence` (`number | null`)
- `committeeCorrectedCategory` (`string | null` — committee override stored for model feedback)
- `priority` (`"low" | "medium" | "high"`)
- `predictedPriority` (`string | null`)
- `status` (`"pending" | "inProgress" | "resolved"`)
- `flatNumber`, `residentName`, `createdByUserId` (`string` -> `users/{uid}`)
- `attachmentUrls` (`string[]` — Firebase Storage paths/URLs under `complaint_attachments/{societyId}/{complaintId}/`)
- `assignedTo` (`string | null`), `committeeRemark` (`string | null`)
- `statusHistory` (`[{ status, changedBy, remark, changedAt }]`)
- `createdAt`, `updatedAt`

### 6. `maintenance_dues/{dueId}`
- `id`, `societyId`
- `flatNumber`, `residentName`, `residentUserId`
- `billingMonth` (`string`, e.g., `"December 2026"`)
- `amount` (`number`)
- `dueDate` (`timestamp`)
- `isPaid` (`bool`), `paidOn` (`timestamp | null`), `paidByUserId` (`string | null`), `receiptNo` (`string | null`)

### 7. `electricity_bills/{billId}`
- `id`, `societyId`
- `flatNumber`, `residentName`, `meterNumber`
- `billingMonth` (`string`)
- `previousReading`, `currentReading`, `unitsConsumed` (`number`)
- `ratePerUnit`, `fixedCharges`, `amount` (`number`)
- `dueDate` (`timestamp`)
- `isPaid` (`bool`), `paidOn` (`timestamp | null`), `receiptNo` (`string | null`)

### 8. `transactions/{txId}` (Payments & Society Ledger)
- `id`, `societyId`
- `title`, `description`, `category`
- `amount` (`number`)
- `type` (`"income" | "expense"`)
- `date` (`timestamp`)
- `referenceNo` (`string | null`)
- `linkedDueId` (`string | null`), `linkedElectricityBillId` (`string | null`), `recordedByUserId` (`string | null`)

### 9. `community_messages/{messageId}` (and `community_chats/{roomId}`)
- `id`, `societyId`, `roomId` (default `"general"`)
- `senderId` (`string` -> `users/{uid}`), `senderName`, `senderRole`, `flatNumber`
- `text`, `attachmentUrls` (`string[]`)
- `createdAt`

### 10. `events_meetings/{eventId}`
- `id`, `societyId`
- `title`, `description`, `eventType` (`"AGM" | "Committee Meeting" | "Cultural Event" | "Maintenance Drive"`)
- `venue`, `scheduledAt`, `organizerName`, `organizerId`
- `agendaItems` (`string[]`)
- `minutesSummary` (`string | null`), `minutesDocumentId` (`string | null` -> `documents/{docId}`), `minutesFileUrl` (`string | null`)
- `status` (`"scheduled" | "completed" | "cancelled"`)

### 11. `documents/{docId}` (Meeting Minutes, AGM Packs, Event Letters, Circulars)
- `id`, `societyId`
- `title`, `type` (`"mom" | "agm" | "eventLetter" | "circular"`)
- `summary`, `content`
- `fileName`, `fileSize`, `storageUrl` (`string | null`)
- `uploadedBy`, `uploadedByUserId`, `uploadedAt`
- `tags` (`string[]`)

### 12. `notifications/{notifId}`
- `id`, `societyId`
- `targetUserId` (`string | null` — `null` targets all approved society users)
- `targetFlatNumber` (`string | null`)
- `type` (`"announcement" | "complaint" | "maintenance" | "electricity" | "event" | "approval"`)
- `title`, `body`, `referenceId` (`string | null`)
- `isRead` (`bool`), `readAt` (`timestamp | null`)
- `createdAt`

### 13. `domestic_workers/{workerId}`
- `id`, `societyId`
- `name`, `serviceType`, `phone`, `assignedFlats` (`string[]`)
- `passId`, `shiftTiming`, `isVerified`, `isInsidePremises`, `idProofType`, `idProofUrl`
- `logs` (`[{ timestampLabel, gate, isEntry, recordedAt }]`)

### 14. `parking_slots/{slotId}`
- `id`, `societyId`
- `slotCode`, `level`, `vehicleType` (`"fourWheeler" | "twoWheeler" | "ev"`)
- `status` (`"occupied" | "vacant" | "visitor"`)
- `allocatedFlat`, `ownerName`, `vehicleNumber`, `vehicleModel`

### 15. `property_listings/{listingId}` & `rental_tenants/{tenantId}`
- `property_listings`: `id`, `societyId`, `flatNumber`, `wing`, `title`, `type` (`"sale" | "rent"`), `bhk`, `areaSqFt`, `priceDisplay`, `furnishing`, `ownerUserId`, `ownerName`, `contactPhone`, `description`, `isApproved`, `isAvailable`, `postedAt`
- `rental_tenants`: `id`, `societyId`, `flatNumber`, `wing`, `ownerUserId`, `tenantName`, `tenantPhone`, `tenantEmail`, `leaseStart`, `leaseEnd`, `monthlyRent`, `securityDeposit`, `policeVerificationStatus` (`"pending" | "verified"`), `agreementDocumentUrl`, `isActive`

### 16. `society_staff/{staffId}` & `emergency_contacts/{contactId}`
- `society_staff`: `id`, `societyId`, `name`, `role`, `shift`, `gateOrZone`, `phone`, `isOnDuty`, `employeeCode`, `joinedDate`
- `emergency_contacts`: `id`, `societyId`, `title`, `subtitle`, `phone`, `category`, `isAvailable24x7`

### 17. `ml_feedback/{feedbackId}` & `ai_chat_sessions/{sessionId}`
- `ml_feedback`: stores committee complaint category/priority corrections for supervised retraining.
- `ai_chat_sessions`: stores society-scoped AI assistant history per `(societyId, userId)`.
