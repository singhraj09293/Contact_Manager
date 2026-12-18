<div align="center">

# 📇 Contacts Manager

**An offline-first Flutter contacts app where the local database is the single source of truth.**

![Flutter](https://img.shields.io/badge/Flutter-3.41.6_stable-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-null_safe-0175C2?logo=dart&logoColor=white)
![State](https://img.shields.io/badge/State-Riverpod-5C6BC0)
![DB](https://img.shields.io/badge/DB-Drift_(SQLite)-003B57?logo=sqlite&logoColor=white)
![Tests](https://img.shields.io/badge/tests-12_passing-brightgreen)

</div>

---

## ✨ Features

- 📜 **Infinite-scroll list** with pull-to-refresh and loading, empty and error states
- 🔎 **Debounced search** (350 ms) by name or email, and it **works offline**
- 👤 **Detail, create, edit and delete** with inline form validation and a delete confirmation
- 📴 **Offline-first:** every change is saved locally first and queued for sync
- 🔁 **Automatic sync** when the connection returns, with exponential backoff and a `failed` state
- 🏷️ **Per-contact sync status:** `synced`, `pending` or `failed`

## 🎬 Demo

> Add your screenshots or GIF here.

| List | Search | Offline create | Synced |
|:---:|:---:|:---:|:---:|
| `screenshots/home.jpg` | `screenshots/search.jpg` | `screenshots/detail.jpg` | `screenshots/add.jpg` |

APK: `build/app/outputs/flutter-apk/app-debug.apk` (attached to the submission).

---

## 🚀 Getting started

**Requirements:** Flutter **3.41.6** (stable)

```bash
git clone <your-repo-url>
cd contact_manager
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

### Run the tests

```bash
flutter test                 # all tests
flutter test --coverage      # coverage report in coverage/lcov.info
```

---

## 🏗️ Architecture

Three layers, and each one only knows the layer below it.

```mermaid
flowchart TD
    UI["Presentation<br/>Screens + Riverpod providers"] --> DOM["Domain<br/>Contact entity, ContactRepository interface, validators"]
    DOM -. implemented by .-> REPO["Data: ContactRepositoryImpl"]
    REPO --> LOCAL["Local: Drift<br/>contacts + sync_queue"]
    REPO --> REMOTE["Remote: Dio<br/>dummyjson.com/users"]
    REPO --> SYNC["SyncEngine"]
    SYNC --> LOCAL
    SYNC --> REMOTE
```

**The golden rule:** the UI only **reads** from the local database. The API only **writes** into the database. The screen updates by itself because it watches a Drift stream.

```
lib/
├── core/
│   ├── di/          Riverpod providers (dependency injection)
│   ├── errors/      Typed AppException (Network, NotFound, Server)
│   └── router/      go_router configuration
└── feature/contact/
    ├── domain/      entity, repository interface, validators
    ├── data/
    │   ├── local/       Drift tables, queries, mappers
    │   ├── remote/      Dio data source + DTO
    │   ├── repository/  repository implementation
    │   └── sync/        SyncEngine
    └── presentation/    list, detail and form screens, controller
```

### 🧠 Technology choices

| Choice | Why |
|---|---|
| **Riverpod** | Gives dependency injection and state in one tool, with little boilerplate. Providers are easy to override with fakes in tests. |
| **Drift (SQLite)** | A real database with reactive streams and transactions, which is exactly what offline-first needs. |
| **Dio** | Timeouts and clean error mapping into our own typed exceptions. |
| **Equatable** | Hand-written immutable models with value equality, with no code generation to maintain. |
| **go_router** | Declarative routes, with no ad-hoc `Navigator.push`. |
| **mocktail** | Simple mocking of the remote data source in tests. |

### 🗄️ Why two tables?

A contact is **data**. A queue item is **work still to do**. They have different lifecycles, so they are stored separately.

| Table | Holds |
|---|---|
| `contacts` | The contacts the UI reads. Has `localId` (made on the phone), a nullable `serverId`, `syncStatus` and an `isDeleted` soft-delete flag. |
| `sync_queue` | Pending create, update and delete jobs, with `attempts`, `nextAttemptAt` and `lastError` for retries. |

---

## 🔄 How sync works

1. Every create, update or delete writes the contact **and** a queue entry in **one transaction**, so the two can never disagree.
2. The UI updates immediately (optimistic).
3. The `SyncEngine` processes due jobs **in order**, and only one run happens at a time.
4. It runs after each write, when the app starts, and when connectivity returns.

| Situation | What happens |
|---|---|
| No internet or timeout | Job stays queued, **attempts are not counted** (being offline is not the job's fault) |
| Server error | `attempts + 1`, retry later with backoff: **4 s → 8 s → 16 s → …** |
| 5 failed attempts | Contact is marked **`failed`** and the error is saved. Editing it resets the retries |
| `404` on update or delete | Treated as success (see the fake server note below) |
| Create succeeds | `serverId` is saved and the status becomes `synced` |

### ⚔️ Conflict and ordering cases

| Case while offline | Result |
|---|---|
| Create, then edit | One queue entry that sends the **latest** data |
| Edit, then edit | One queue entry, with retry counters reset |
| Create, then delete | Row **erased**, queue entry removed, **nothing is sent** |
| Edit a server contact, then delete | Old queue entries dropped, only a **delete** is sent |
| Delete while a create is mid-sync | Engine notices the contact is gone and drops the job instead of crashing |
| Refresh from the server | Never overwrites rows that are `pending`, `failed` or deleted, so deleted contacts do not come back |

### 🧪 Fake server note

`dummyjson.com` accepts create, update and delete but **does not persist them**. A contact created through it will not really exist later, so a follow-up update or delete can return `404`. The app reflects changes in the local database and the queue, and treats that `404` as "done".

---

## 🛡️ Edge cases handled

| Edge case | How |
|---|---|
| First launch with no internet | Empty state with an offline message, no crash and no endless spinner |
| Connection drops mid-pagination or mid-sync | Error banner with Retry. Local data stays, queued jobs wait and retry |
| Fast typing with a slow earlier request | The screen shows only the database, and the API only writes into it, so an old response cannot overwrite newer results |
| Double-tap Save | The button is disabled while saving |
| Very long names | Single-line ellipsis in the list |
| Invalid input | Inline errors for name, email and phone |

---

## ✅ Testing

**12 tests, all passing.**

| Suite | What it covers |
|---|---|
| Repository (5) | Refresh saves locally as `synced` · refresh keeps pending edits · refresh does not resurrect deleted contacts · create then delete leaves an empty queue · offline refresh throws but keeps local data |
| Sync engine (6) | Online create syncs · offline keeps the job and counts no attempts · server error increases attempts · `failed` after max attempts · `404` on delete counts as done · backoff doubles |
| Widget (1) | The list screen shows contacts from the stream |

Repository and sync logic are tested with an **in-memory Drift database** and a **mocked remote data source** (mocktail).

> Coverage of the data and domain layers: **~XX%** (replace with the number from `flutter test --coverage`).

---

## 📋 Status

**Completed**
- List with pagination, pull-to-refresh and states
- Debounced search that works offline
- Detail, create, edit and delete with validation and confirmation
- Offline queue, automatic sync, exponential backoff and `failed` state
- Unit and widget tests

**Skipped (out of time or optional)**
- Persisted light and dark theme
- CI workflow
- Golden tests and sort options

**Known issues**
- Pagination uses `skip = number of local contacts`, which can drift if offline-created contacts exist.
- Search only finds contacts already in the local database, plus any the online search has just added.
- The sync status is shown on the detail screen, not as a badge on each list row.

## 📝 Assumptions

- The contact name is split at the **first space** into `firstName` and `lastName` for the API. Names with a single word have an empty last name.
- `dummyjson.com/users` is a demo API, so real persistence is not expected.
- Phone numbers are valid with 7 to 15 digits, ignoring spaces, dashes, brackets and `+`.

---

<div align="center">

Built for the Flutter Developer take-home assignment 🧑‍💻

</div>