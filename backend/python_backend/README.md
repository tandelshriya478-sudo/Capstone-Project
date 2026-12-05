# SocietyAI Backend (Firebase + FastAPI + Scikit-learn + NLTK)

Complete multi-society backend for the **SocietyAI** Flutter application. Enforces strict society-level data isolation (`societyId`), Firebase ID token verification, Role-Based Access Control (`resident` vs `committee`), Scikit-learn complaint categorization & priority prediction, Pandas/NumPy society analytics, and an NLTK NLP chatbot & document search engine.

---

## 1. Folder Structure

```text
backend/
  firebase/
    firestore.rules           # Society-isolated & role-based Cloud Firestore rules
    firestore.indexes.json    # Composite indexes for Firestore queries
    storage.rules             # Size/MIME-validated Firebase Storage rules
    SCHEMA.md                 # Complete database schema & collections reference
  python_backend/
    app/
      main.py                 # FastAPI entrypoint & router wiring
      config.py               # Environment settings (.env)
      database/
        firebase_client.py    # Firebase Admin SDK (Auth, Firestore, Storage, FCM)
        repository.py         # Firestore & isolated test repositories
      models/
        schemas.py            # Pydantic v2 request/response models & enums
      services/
        auth_service.py       # Society/Resident registration, approvals, RBAC
        complaint_service.py  # Complaints, attachments, status & ML feedback
        billing_service.py    # Maintenance dues, electricity bills & ledger
        society_service.py    # Announcements, chat, events, docs, workers, parking
        notification_service.py # Notifications + FCM push hook
        analytics_service.py  # Pandas + NumPy society metrics aggregation
      ai_ml/
        dataset.py            # Bootstrap labeled complaints + feedback ingestion
        complaint_classifier.py # Scikit-learn TF-IDF + LogisticRegression classifier
        priority_predictor.py # TF-IDF + NumPy urgency feature priority predictor
      nlp/
        preprocessor.py       # NLTK tokenization, stopword removal & stemming
        chatbot.py            # Authorized multi-society NLP assistant
        doc_search.py         # NLTK + TF-IDF cosine-similarity document search
      routes/                 # Modular FastAPI routers under /api/v1/*
      utils/                  # Auth dependencies, custom exceptions, ID helpers
    tests/                    # Pytest integration suite
    requirements.txt
    .env.example
```

---

## 2. Prerequisites & Dependencies

- Python 3.11+ (verified on Python 3.13.5)
- Flutter SDK (for client integration & widget tests)
- Firebase CLI (`npm install -g firebase-tools`) for deploying rules/indexes or running local emulators

Install Python dependencies:

```bash
cd backend/python_backend
python -m venv .venv
# Windows PowerShell:
.venv\Scripts\Activate.ps1
# macOS/Linux:
# source .venv/bin/activate

pip install -r requirements.txt
```

Required packages (`requirements.txt`):
`fastapi`, `uvicorn[standard]`, `pydantic`, `pydantic-settings`, `python-dotenv`, `firebase-admin`, `google-cloud-firestore`, `google-cloud-storage`, `scikit-learn`, `nltk`, `pandas`, `numpy`, `python-multipart`, `httpx`, `pytest`.

---

## 3. Firebase Setup Instructions

1. Create a Firebase project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable:
   - **Authentication** (Email/Password sign-in provider)
   - **Cloud Firestore**
   - **Firebase Storage**
   - **Firebase Cloud Messaging (FCM)**
3. Generate a Firebase Admin Service Account key (`Project Settings -> Service Accounts -> Generate new private key`).
   - Save it outside git (for example `backend/python_backend/secrets/firebase-adminsdk.json` — ignored by `backend/.gitignore`).
   - **Never commit `.env` or service account JSON files.**
4. Configure environment variables:
   ```bash
   cp backend/python_backend/.env.example backend/python_backend/.env
   ```
   Set `FIREBASE_BACKEND_MODE=firebase`, `FIREBASE_SERVICE_ACCOUNT_PATH=...`, and `FIREBASE_STORAGE_BUCKET=<project-id>.appspot.com`.
5. Deploy Firebase rules & indexes (requires `firebase-tools`):
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes,storage
   ```
6. Configure Flutter Firebase client options (when connecting to your live Firebase project):
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Pass `DefaultFirebaseOptions.currentPlatform` to `FirebaseSyncService.tryInitialize(options: DefaultFirebaseOptions.currentPlatform)` in `lib/main.dart`.

---

## 4. Running the FastAPI Backend Locally (With or Without Firebase)

From `backend/python_backend/`:

```bash
uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```

- **No Firebase account yet?** Leave `.env` unset (`FIREBASE_BACKEND_MODE=auto` in development): FastAPI automatically uses salted PBKDF2 passwords + HS256 JWT tokens (`/api/v1/auth/login`) and persists societies, users, complaints, notices, bills, and chat to `backend/python_backend/.local_db.json` (git-ignored).
- Interactive Swagger / OpenAPI docs: `http://127.0.0.1:8000/docs`
- Health endpoint: `http://127.0.0.1:8000/health`

To point Flutter to a custom API URL:

```bash
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

---

## 5. REST API Endpoints Reference (`/api/v1`)

| Module | Method & Path | Access | Purpose |
| --- | --- | --- | --- |
| Health | `GET /health` | Public | Server & persistence status |
| Auth | `POST /api/v1/auth/register-society` | Public | Register society + generate Society ID + Committee Admin |
| Auth | `POST /api/v1/auth/register-resident` | Public | Register resident (`pending` approval) under Society ID |
| Auth | `POST /api/v1/auth/session-sync` | Firebase Token | Verify token, return role, approval status & society |
| Auth | `GET /PUT /api/v1/auth/me` | Firebase Token | Fetch or update own profile / FCM token / language |
| Auth | `POST /api/v1/auth/logout` | Firebase Token | Revoke Firebase refresh tokens |
| Society | `GET /api/v1/societies/{society_id}/public` | Public | Lookup Society name & wings for signup |
| Society | `GET /api/v1/societies/current` | Approved User | Get own society profile |
| Society | `GET /api/v1/societies/current/stats` | Approved User | Society resident/flat/complaint overview counts |
| Flats | `GET /POST /api/v1/societies/flats` | Approved / Committee | List or add wing/flat records |
| Members | `GET /api/v1/members/residents` | Committee | List residents in own society |
| Members | `GET /api/v1/members/residents/pending-count` | Committee | Count pending resident approvals |
| Members | `POST /api/v1/members/residents/{id}/review` | `canVerifyResidents` | Approve or reject a resident |
| Members | `GET /POST /api/v1/members/committee` | Committee / `canManageCommittee` | List or create committee member |
| Members | `POST /api/v1/members/committee/promote/{id}` | `canManageCommittee` | Promote approved resident to committee |
| Members | `PATCH /api/v1/members/committee/{id}/permissions` | `canManageCommittee` | Update verification/management flags |
| Notices | `GET /POST /PATCH /DELETE /api/v1/announcements` | Approved / Committee | Manage & view society notices |
| Complaints | `GET /POST /api/v1/complaints` | Approved User | List & submit complaints (with Scikit-learn prediction) |
| Complaints | `POST /api/v1/complaints/{id}/attachments` | Approved User | Upload complaint image attachment (`<= 5 MB`) |
| Complaints | `PATCH /DELETE /api/v1/complaints/{id}` | Committee | Update status/priority/category/remarks & notify resident |
| Maintenance | `GET /POST /api/v1/billing/maintenance` | Approved / Committee | View own flat dues (resident) or all dues (committee); create dues |
| Maintenance | `POST /api/v1/billing/maintenance/{id}/pay` | Flat Owner / Committee | Pay due, issue receipt & create income ledger transaction |
| Electricity | `GET /POST /api/v1/billing/electricity` | Approved / Committee | Meter-based billing (`units * rate + fixedCharges`) |
| Electricity | `POST /api/v1/billing/electricity/{id}/pay` | Flat Owner / Committee | Pay electricity bill & log receipt |
| Ledger | `GET /POST /api/v1/billing/transactions` | Approved / Committee | Society income & expense ledger |
| Chat | `GET /POST /DELETE /api/v1/chat/messages` | Approved User | Real-time society community chat |
| Events | `GET /POST /api/v1/events` | Approved / Committee | Events & meetings schedule |
| Events | `PATCH /api/v1/events/{id}/minutes` | Committee | Save meeting minutes (MOM) summary & file link |
| Documents | `GET /POST /DELETE /api/v1/documents` | Approved / Committee | AGM, MOM, Circulars & Event Letters |
| Documents | `POST /api/v1/documents/{id}/file` | Committee | Upload document file to Firebase Storage (`<= 15 MB`) |
| Alerts | `GET /PATCH /api/v1/notifications` | Approved User | List notifications & mark as read |
| Alerts | `POST /api/v1/notifications/broadcast` | Committee | Broadcast society/flat alert + FCM multicast |
| Services | `/api/v1/services/parking`, `/workers`, `/properties`, `/tenants`, `/staff`, `/emergency-contacts` | Approved / Committee | Operations modules scoped by `societyId` |
| ML | `POST /api/v1/ml/complaints/classify` | Approved User | Predict category & priority for text |
| ML | `POST /api/v1/ml/complaints/feedback` | Committee | Record committee correction for retraining |
| ML | `POST /api/v1/ml/retrain` & `GET /api/v1/ml/metrics` | Committee | Retrain with feedback & view holdout evaluation metrics |
| Analytics | `GET /api/v1/analytics/summary` | Approved User | Pandas/NumPy society complaint, billing & cashflow analytics |
| NLP | `POST /api/v1/ai/chat` | Approved User | NLTK chatbot with flat/society isolation & fallback |
| NLP | `POST /api/v1/ai/documents/search` | Approved User | NLTK + TF-IDF cosine search over society documents |

---

## 6. AI/ML Model & Evaluation Note

- The complaint category classifier (`TfidfVectorizer + LogisticRegression`) and priority predictor (`TF-IDF + NumPy urgency features + LogisticRegression`) bootstrap on a labeled synthetic dataset (`app/ai_ml/dataset.py`).
- Stratified holdout metrics (`holdoutAccuracy`, `holdoutMacroF1`) are measured at training time and exposed at `/api/v1/ml/metrics` together with a dataset provenance notice. Real-world production accuracy requires collecting labeled society complaints and committee feedback (`/api/v1/ml/complaints/feedback` + `/api/v1/ml/retrain`).

---

## 7. Running Tests & Verification

Backend automated test suite (`pytest`):

```bash
pytest backend/python_backend/tests -v
```

Flutter static analysis & tests:

```bash
flutter analyze
flutter test
```
