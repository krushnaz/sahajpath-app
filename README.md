# sahajpath-app — Mobile Application (Flutter)

> **Status: foundation implemented.** See `docs/FLUTTER_ARCHITECTURE.md` and `docs/IMPLEMENTATION_STATUS.md`.
> Run: `flutter pub get && flutter test`; `flutter run --dart-define=API_BASE_URL=...`.
> The backend parent/student endpoints it needs are not built yet (`docs/API_DOCUMENTATION.md`).

## Decision

The PRD specifies React Native CLI. The project owner has chosen **Flutter** instead
(see `DEC-007` in `docs/decisions/architecture-decisions.md`). Platform scope (Android only
per PRD, or Android + iOS) must still be confirmed before mobile development starts.

## Planned audiences

Student (student ID + PIN), Parent (phone OTP) and Franchise Owner (phone OTP) — PRD pages 4–5.

## Planned architecture

Feature-first, with BLoC/Cubit for state management (`flutter_bloc`).

```text
lib/
├── app/                    # App widget, root providers, bootstrap
├── core/
│   ├── config/             # Flavors (dev/staging/prod), env values via --dart-define
│   ├── constants/
│   ├── di/                 # Dependency registration
│   ├── errors/             # Failure types mapped from API { code, message, details }
│   ├── network/            # HTTP client, auth/refresh interceptors, WebSocket client
│   ├── routing/            # Router configuration and route guards
│   ├── theme/              # Design tokens aligned with the web apps
│   ├── utils/
│   └── widgets/            # Shared widgets (loading/error/empty states)
└── features/<feature>/
    ├── data/               # datasources (remote/local), models (DTOs), repositories
    └── presentation/       # bloc/ (Cubit or Bloc), pages/, widgets/
```

Features: `authentication`, `onboarding`, `ai_tutor`, `learning`, `digital_blackboard`,
`content_library`, `assessment`, `progress`, `parent`, `franchise`.

A `domain/` layer (entities, use cases) is added to a feature **only** when it has business
rules worth isolating from data mapping — not by default.

### State management

- **Cubit** for simple screen state (forms, toggles, single request flows).
- **Bloc** where event ordering matters (tutor session stream, barge-in, reconnect).
- One state management approach only; no Provider/Riverpod/GetX mix.

### Rules carried over from the platform

- No AI provider keys in the app; all AI calls go through the backend.
- Tokens stored in platform secure storage only.
- Google Play Families compliance: no advertising ID, compliant SDKs only.
- Child data minimisation in logs and crash reports.

## Starting mobile development (later)

1. Confirm platforms and minimum OS versions.
2. Run `flutter create --org <client-org> --platforms android .` inside this directory
   (it will keep the existing `lib/` folders).
3. Add `flutter_bloc`, routing, HTTP and secure-storage packages after approval.
4. Generate API models from the backend OpenAPI spec (`/api/docs-json`).
