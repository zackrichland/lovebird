# UI Flows

## Home / Inbox Flow

1. App launches into `HomeView`.
2. `HomeViewModel`:
   - Loads initial `doodles` from Supabase for the current conversation (e.g., `currentConversationId` constant).
   - Starts realtime subscription to `doodles` table for that conversation.
3. `HomeView`:
   - Shows a header like "LoveNote".
   - Shows a vertical list:
     - Each row shows:
       - Small thumbnail preview of the doodle.
       - "You" or "Partner".
       - Time (e.g., "5 min ago").
   - Floating button or toolbar button: **New Doodle**.
4. Tapping a doodle row (optional in v1):
   - Opens `DoodleDetailView` showing the full image.
   - This can be added later; v1 can be list-only.

## New Doodle Flow

1. User taps **New Doodle**.
2. Navigate to `DoodleView`.
3. `DoodleView` layout:
   - Navigation bar:
     - Left: Cancel (dismiss without saving).
     - Right: Send (disabled if canvas is empty).
   - Main: `DrawingPadView` (PencilKit canvas).
   - Bottom toolbar:
     - Color palette: row of circular color buttons.
     - Brush size selector: slider or segmented control for S / M / L.
     - Undo button.
     - Clear button.
4. When user taps **Send**:
   - `DoodleViewModel` asks `DrawingPadView` for image data (PNG).
   - Shows a small progress indicator if needed.
   - Calls repository:
     - Upload image to Supabase Storage.
     - Insert `doodles` row.
   - On success:
     - Dismiss `DoodleView`.
     - Home automatically shows the new doodle via realtime subscription (or a manual reload fallback).


