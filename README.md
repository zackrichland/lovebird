# Lovebird

### Send a hand-drawn moment to the person you love—and put it on their Home Screen

Lovebird is a native iOS experience for couples to exchange personal doodles in real time. A user draws with Apple Pencil or touch, sends the note to a paired partner, and the latest message appears in the app, a Home Screen or Lock Screen widget, and Live Activity surfaces.

The product intentionally makes communication smaller and more intimate: no feed, no engagement loop, just a lightweight ritual between two people.

## Experience at a glance

- Draw naturally with PencilKit, multiple colors, brush controls, undo, and clear
- Pair two accounts with shareable invite codes
- Send PNG doodles through Supabase Storage and Postgres
- Receive new doodles instantly through Supabase Realtime
- Surface the latest note in WidgetKit across multiple widget families
- Show delivery moments with ActivityKit Live Activities
- Register devices for push notifications and deep-link handling
- Authenticate with email/password or Sign in with Apple

## How it works

```mermaid
sequenceDiagram
    participant A as Sender
    participant App as Lovebird iOS
    participant S as Supabase
    participant B as Partner device
    A->>App: Draw and tap Send
    App->>S: Upload PNG to Storage
    App->>S: Insert doodle metadata
    S-->>B: Realtime insert event
    B->>S: Download image
    B->>B: Refresh inbox, widget, and Live Activity
```

## System architecture

Lovebird uses a deliberately thin client architecture around a repository abstraction. SwiftUI views and observable view models own presentation state; the repository handles Postgres, Storage, and Realtime; an App Group shares the latest image with WidgetKit.

| Layer | Technology | Responsibility |
|---|---|---|
| App UI | SwiftUI | Onboarding, inbox, drawing, profile, and partner flows |
| Drawing | PencilKit | Native low-latency canvas and stroke data |
| State | ObservableObject / async-await | View state and asynchronous workflows |
| Backend | Supabase Auth, Postgres, Storage, Realtime | Identity, pairing, doodle records, images, and sync |
| System surfaces | WidgetKit, ActivityKit, App Groups | Widgets, Live Activities, and shared image state |
| Notifications | APNs + Supabase device tokens | Background notification delivery |

## Product and engineering highlights

### Partner pairing

Invite-code models and onboarding state connect exactly two users to a shared conversation. The pairing flow is separated from authentication so account creation, reconnection, and partnership state can evolve independently.

### Real-time media delivery

Images are stored once in Supabase Storage while small metadata records drive realtime updates. This keeps database events light and lets clients render optimized images from a stable URL.

### Widget data bridge

The app writes the latest doodle and metadata into an App Group container, then explicitly refreshes WidgetKit timelines. The widget does not need direct database credentials and can render offline from shared local state.

### Native platform depth

The codebase goes beyond a standard CRUD app: it integrates PencilKit, WidgetKit, ActivityKit, APNs, Sign in with Apple, haptics, media animations, and multiple iOS lifecycle paths.

## Repository guide

```text
LoveNote/LoveNote/
  Models/             Profiles, partnerships, invite codes, doodles
  Services/           Auth, Supabase repository, onboarding, Live Activities
  ViewModels/         Home, drawing, onboarding, and profile state
  Views/              SwiftUI product surfaces
  Shared/             App Group and widget data contracts
LoveNote/widgets/     Home Screen, Lock Screen, and Live Activity extensions
Docs/                 Architecture, schemas, UI flows, roadmap, and setup
```

## Local development

Requirements: Xcode, iOS 17+, a Supabase project, and a signing team when testing widgets, App Groups, Sign in with Apple, or push notifications.

1. Open `LoveNote/LoveNote.xcodeproj`.
2. Configure the Supabase client expected by `SupabaseConfig`.
3. Apply the schema and storage policies documented in `Docs/`.
4. Confirm that the app and widget targets share the configured App Group.
5. Run two accounts or devices to exercise pairing and realtime delivery.

## Implementation status

The repository contains the working application architecture for authentication, partner pairing, drawing, upload, realtime inbox updates, widgets, device-token registration, and Live Activities. Subscription UX and production hardening remain product work rather than prerequisites for understanding the core system.

## What this project demonstrates

- Translating an emotional product idea into a small, coherent interaction model
- Designing shared contracts across an iOS app, backend, widget extension, and notification path
- Shipping asynchronous media workflows with realtime recovery
- Using native Apple frameworks where they materially improve the experience
- Maintaining a backend boundary that can scale beyond a prototype

Detailed architecture and database notes live in [`Docs/`](Docs/README.md).
