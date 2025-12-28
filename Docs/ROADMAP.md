# Roadmap

## Phase 1 – Core Trackpad + Single Conversation

- [ ] Implement Supabase client + `LoveNoteRepository`.
- [ ] Implement Doodle data model.
- [ ] Implement `HomeView` + `HomeViewModel`:
  - [ ] Static `currentConversationId`.
  - [ ] Load initial doodles from Supabase.
  - [ ] Subscribe to realtime doodle inserts.
- [ ] Implement `DrawingPadView` using PencilKit.
- [ ] Implement `DoodleView` + `DoodleViewModel`:
  - [ ] Color palette.
  - [ ] Brush size selector.
  - [ ] Undo and Clear.
  - [ ] Send (export PNG → upload → insert row).
- [ ] Basic error handling and loading indicators.

## Phase 2 – Pairing + Multiple Conversations

- [ ] Device-level user ID + display name.
- [ ] Create/join conversation via invite code.
- [ ] Store and switch between conversations.

## Phase 3 – Widgets

- [ ] App Group setup.
- [ ] Write latest doodle to shared container.
- [ ] WidgetKit extension (Home + Lock).
- [ ] UI for widget configuration (select conversation if multiple).

## Phase 4 – Polish

- [ ] Better thumbnails in inbox.
- [ ] Confetti / haptics on send.
- [ ] Read indicators.
- [ ] Simple settings screen.


