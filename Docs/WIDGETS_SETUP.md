# Lovebird Widgets & Live Activities

Complete documentation for the widget extension and Live Activities feature.

---

## Table of Contents

1. [Bundle Identifiers](#bundle-identifiers)
2. [App Group](#app-group)
3. [How It Works](#how-it-works)
4. [Data Flow](#data-flow)
5. [Widget Families](#widget-families)
6. [Live Activities](#live-activities)
7. [File Structure](#file-structure)
8. [Supabase Setup](#supabase-setup)
9. [Design Tokens](#design-tokens)
10. [Troubleshooting](#troubleshooting)

---

## Bundle Identifiers

| Target | Bundle ID |
|--------|-----------|
| Main App | `com.zack.lovebird` |
| Widget Extension | `com.zack.lovebird.widgets` |

---

## App Group

**Identifier:** `group.com.zack.lovebird`

Both the main app and widget extension share this App Group container to exchange data.

### Shared Container Contents

```
group.com.zack.lovebird/
├── latest_doodle.png      # The actual doodle image
└── doodle_metadata.json   # Info about the doodle:
                           # {
                           #   "imageFileName": "latest_doodle.png",
                           #   "senderName": "Partner",
                           #   "timestamp": "2025-12-04T...",
                           #   "isFromPartner": true,
                           #   "partnerAvatarEmoji": "💕",
                           #   "conversationId": "uuid..."
                           # }
```

---

## How It Works

### The Big Picture

```
┌─────────────────────────────────────────────────────────────────┐
│                         YOUR iPHONE                             │
│                                                                 │
│   ┌─────────────┐      ┌──────────────┐      ┌─────────────┐   │
│   │  Lovebird   │      │   Shared     │      │   Widget    │   │
│   │    App      │ ───► │   Mailbox    │ ◄─── │  Extension  │   │
│   │             │      │ (App Group)  │      │             │   │
│   └─────────────┘      └──────────────┘      └─────────────┘   │
│         │                                           │          │
│         ▼                                           ▼          │
│   Live Activity                              Home Screen       │
│   (Dynamic Island                            Lock Screen       │
│    & Lock Screen)                            Widgets           │
└─────────────────────────────────────────────────────────────────┘
```

### Key Components

| Component | Location | Purpose |
|-----------|----------|---------|
| `AppGroupManager` | Main App | Reads/writes files to shared folder |
| `SharedDoodleData` | Main App | Data model for widget metadata |
| `WidgetAppGroupManager` | Widget Extension | Reads from shared folder |
| `DoodleTimelineProvider` | Widget Extension | Supplies data to widget views |
| `LiveActivityManager` | Main App | Controls Dynamic Island alerts |

---

## Data Flow

### When Partner Sends a Doodle

```
Partner's Phone
      │
      ▼
Supabase Server (doodles table + storage)
      │
      ▼
Your App (Realtime subscription detects new doodle)
      │
      ├──► Download image from Supabase Storage
      │
      ├──► Save to App Group (AppGroupManager.saveAndRefresh)
      │         • latest_doodle.png
      │         • doodle_metadata.json
      │
      ├──► WidgetCenter.shared.reloadAllTimelines()
      │
      └──► LiveActivityManager.startNewDoodleActivity()
                  │
                  ▼
            Dynamic Island shows "New LoveNote!"
```

### When You Send a Doodle

```
You draw on canvas
      │
      ▼
Tap "Send"
      │
      ├──► Export canvas to PNG (canvasView.exportPNG())
      │
      ├──► Upload to Supabase Storage
      │         • Path: {conversationId}/{doodleId}.png
      │         • IMPORTANT: Use lowercase UUIDs!
      │
      ├──► Insert row in doodles table
      │
      ├──► Save to App Group (widget shows "From You")
      │
      └──► LiveActivityManager.updateToDelivered()
```

### Widget Refresh Flow

1. Main app saves doodle to App Group
2. Calls `WidgetCenter.shared.reloadAllTimelines()`
3. iOS wakes up widget extension
4. `DoodleTimelineProvider.getTimeline()` is called
5. Provider reads from App Group via `WidgetAppGroupManager`
6. Returns `Timeline` with new entry
7. Widget UI updates with new doodle

---

## Widget Families

| Family | Size | Content | Use Case |
|--------|------|---------|----------|
| `systemSmall` | 169×169 pt | Square doodle thumbnail + heart | Quick glance |
| `systemMedium` | 360×169 pt | Doodle + "From Partner" + time | Most info at a glance |
| `systemLarge` | 360×376 pt | Full envelope-themed display | Best doodle visibility |
| `accessoryRectangular` | Lock screen | Compact thumbnail + text | Lock screen info |
| `accessoryCircular` | Lock screen | Heart icon with indicator | Minimal lock screen |
| `accessoryInline` | Lock screen | "New LoveNote" text only | Inline with time |

### Widget Views

- `LargeWidgetView` - Envelope paper background, large doodle frame, footer with sender + time
- `MediumWidgetView` - Horizontal layout: thumbnail left, info right
- `SmallWidgetView` - Square doodle with small footer
- `LockScreenRectangularView` - Compact for lock screen
- `LockScreenCircularView` - Heart with notification dot
- `LockScreenInlineView` - Text only

---

## Live Activities

### When to Trigger

| Trigger | Activity Type |
|---------|---------------|
| Partner starts drawing | `startDrawingActivity()` - "Partner is drawing..." |
| New doodle received | `startNewDoodleActivity()` - "New LoveNote!" |
| You send a doodle | `updateToDelivered()` - "LoveNote Delivered" |

### Activity Attributes

```swift
struct DoodleActivityAttributes: ActivityAttributes {
    let partnerName: String
    let conversationId: UUID
    
    struct ContentState: Codable, Hashable {
        var status: DoodleActivityStatus  // .drawing, .sent, .delivered
        var timestamp: Date
        var message: String
    }
}
```

### Dynamic Island States

| State | Compact | Expanded |
|-------|---------|----------|
| Drawing | `💕 Drawing...` | Partner name + "Drawing a LoveNote..." |
| Sent | `💕 New!` | "New LoveNote received!" + "Tap to view" |
| Delivered | `💕 Sent ✓` | "LoveNote delivered" |

### Info.plist Requirements

Add to main app's Info.plist:
```xml
<key>NSSupportsLiveActivities</key>
<true/>
<key>NSSupportsLiveActivitiesFrequentUpdates</key>
<true/>
```

---

## File Structure

```
LoveNote/
├── LoveNote/                          # Main App Target
│   ├── LoveNote.entitlements          # App Groups, Push, Sign in with Apple
│   ├── Shared/
│   │   ├── AppGroupManager.swift      # Write to App Group
│   │   └── SharedDoodleData.swift     # Data model for widget
│   ├── Services/
│   │   └── LiveActivityManager.swift  # Control Live Activities
│   └── ViewModels/
│       ├── HomeViewModel.swift        # Triggers widget refresh on new doodle
│       └── DoodleViewModel.swift      # Saves sent doodle to widget
│
├── widgets/                           # Widget Extension Target
│   ├── Info.plist
│   ├── widgets.swift                  # Widget views + timeline provider
│   ├── widgetsLiveActivity.swift      # Live Activity views
│   └── widgetsBundle.swift            # Widget bundle entry point
│
└── widgetsExtension.entitlements      # App Groups for widget
```

---

## Supabase Setup

### Required: Storage Bucket

1. Go to Supabase Dashboard → Storage
2. Create bucket named **`doodles`**
3. Settings:
   - **Public bucket:** Yes (toggle ON)
   - **File size limit:** 5MB (optional)
   - **Allowed MIME types:** `image/png`

### Required: Storage Policies

Run `storage_policies.sql` or ensure these policies exist:

```sql
-- Users can upload to their conversation folders
create policy "Users can upload doodles to their conversations"
  on storage.objects for insert
  with check (
    bucket_id = 'doodles'
    and auth.uid() is not null
    and (storage.foldername(name))[1] in (
      select c.id::text from public.conversations c
      join public.partnerships p on c.partnership_id = p.id
      where p.user1_id = auth.uid() or p.user2_id = auth.uid()
    )
  );

-- Users can view doodles in their conversations
create policy "Users can view doodles in their conversations"
  on storage.objects for select
  using (
    bucket_id = 'doodles'
    and (storage.foldername(name))[1] in (
      select c.id::text from public.conversations c
      join public.partnerships p on c.partnership_id = p.id
      where p.user1_id = auth.uid() or p.user2_id = auth.uid()
    )
  );
```

### Important: UUID Case Sensitivity

PostgreSQL stores UUIDs as lowercase (`75c0fadc-...`), but iOS `UUID.uuidString` returns uppercase (`75C0FADC-...`).

**The app uses `.lowercased()` when creating storage paths:**
```swift
let fileName = "\(conversationId.uuidString.lowercased())/\(doodleId.uuidString.lowercased()).png"
```

This ensures the folder name matches what the RLS policy expects.

---

## Design Tokens

### Colors

| Token | Hex | Usage |
|-------|-----|-------|
| `loveNotePink` | `#FF5C7C` | Accent, hearts, highlights |
| `loveNoteBackground` | `#F5F3F7` | App background |
| `envelopePaperLight` | `#F7F3EC` | Widget background top |
| `envelopePaper` | `#FCFAF6` | Widget background center |
| `envelopePaperDark` | `#F0EBE0` | Widget background bottom |

### Typography

```swift
// Headers
.font(.system(size: 16, weight: .semibold, design: .rounded))

// Body
.font(.system(size: 13, weight: .medium, design: .rounded))

// Timestamps
.font(.system(size: 11, weight: .regular, design: .rounded))
```

---

## Troubleshooting

### Widget Not Updating?

1. **Check App Group** - Both targets must have `group.com.zack.lovebird`
2. **Check file save** - Add print statements to `AppGroupManager.saveLatestDoodle()`
3. **Force refresh** - Call `WidgetCenter.shared.reloadAllTimelines()` after saving
4. **Timeline policy** - We use `.never`, so only app can trigger refresh

### Storage Upload Fails with 403?

1. **Bucket exists?** - Must be named exactly `doodles`
2. **Bucket public?** - Toggle must be ON
3. **Policies applied?** - Run `storage_policies.sql`
4. **UUID case?** - Must use lowercase in file paths (fixed in code)

### Live Activity Not Appearing?

1. **Info.plist** - Add `NSSupportsLiveActivities = YES`
2. **Foreground only** - Activities can only START when app is in foreground
3. **Device support** - Dynamic Island requires iPhone 14+
4. **Simulator limits** - Some features only work on real device

### Doodle Not Showing in Partner's Widget?

1. **Different devices** - Each phone has its own App Group
2. **Realtime subscription** - Partner's app must be running to receive
3. **Push notifications** - For background updates, need APNs setup (not yet implemented)

### Multiple App Icons on Simulator?

- You ran the `widgetsExtension` scheme directly
- Delete the extra app icon
- Always run the **LoveNote** scheme (main app)

---

## Apple Developer Portal Configuration

### Registered Identifiers

1. **App ID:** `com.zack.lovebird`
   - App Groups: Enabled
   - Push Notifications: Enabled
   - Sign in with Apple: Enabled
   - In-App Purchase: Enabled

2. **App ID:** `com.zack.lovebird.widgets`
   - App Groups: Enabled

3. **App Group:** `group.com.zack.lovebird`
   - Linked to both App IDs

---

## Future Enhancements

### Push Notifications (Not Yet Implemented)

To update widgets when app is closed:
1. Create APNs Key in Apple Developer Portal
2. Download .p8 file
3. Configure Supabase push integration
4. Create Edge Function to send pushes on new doodle

### Widget Configuration

If supporting multiple conversations:
- Use `IntentConfiguration` instead of `StaticConfiguration`
- Let user pick which conversation to display
