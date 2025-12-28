# Architecture

This doc defines how the LoveNote app is structured.

## App Modules

- `LoveNoteApp` (root SwiftUI app)
- `Home` module
  - `HomeView`
  - `HomeViewModel`
- `Doodle` module
  - `DoodleView`
  - `DoodleViewModel`
  - `DrawingPadView` (SwiftUI wrapper around PencilKit)
- `SupabaseClient` / `Backend` module
  - `BackendEnvironment`
  - `LoveNoteRepository` (abstracts Supabase operations)
- (Later) `WidgetExtension` module

## Data Model

Core entities:

- **Conversation**
  - Represents a shared board between 2 users.
  - For v1, we can hardcode a single `conversation_id` in the client so we don't have to implement pairing yet.
- **Doodle**
  - Represents a single drawing.

See `DATA_MODELS.md` for concrete types.

## Data Flow

1. **Home Screen**
   - On appear, `HomeViewModel`:
     - Loads initial doodles list from Supabase.
     - Subscribes to Supabase Realtime on `doodles` where `conversation_id == currentConversationId`.
   - Any new `doodles` row triggers an update of the list.

2. **Doodle Screen**
   - `DoodleViewModel` owns the current canvas state (color, brush width, etc).
   - The actual strokes are managed by `DrawingPadView` (PencilKit).
   - On `Send`:
     - Ask `DrawingPadView` for a rendered `UIImage` or PNG `Data`.
     - `LoveNoteRepository` uploads this image to Supabase Storage.
     - After upload, repository inserts a `doodles` row with:
       - `image_url`
       - `conversation_id`
       - `sender_id`
       - `created_at`
     - On success, navigate back to Home.

3. **Realtime**
   - `LoveNoteRepository` exposes a method to listen to doodles:
     - e.g. `func subscribeToDoodles(conversationId: String, onChange: @escaping ([Doodle]) -> Void)`
   - Internally it uses Supabase Realtime to listen for `INSERT` events on the `doodles` table.

4. **Widgets (Future)**
   - The app will write the latest doodle image to a shared App Group container whenever a new doodle is received or sent.
   - WidgetKit will read that image and display it in the widget.
   - For now this is just architectural intent; implementation is deferred.

## Navigation

- Use a simple `NavigationStack` from the root:
  - `HomeView` is root.
  - Pushing `DoodleView` when user taps "New Doodle".
  - Pushing `DoodleDetailView` (optional, for full-screen viewing of a past doodle) in a later iteration.

## Error Handling

- For v1, errors can be surfaced with basic alerts/snackbars:
  - Upload failure
  - Realtime subscription failure
  - Initial load failure
- Repository methods return `async`/`await` and `throws`.


