# Data Models

These are the Swift data models the app will use.

## Conversation

For v1 we only need a single conversation, but we define a model anyway.

```swift
struct Conversation: Identifiable, Codable {
    let id: String          // UUID from Supabase
    let title: String       // optional, could be "You & Partner"
    let createdAt: Date
}
```

In v1, we can hardcode a `conversationId` constant (e.g. from environment or a config file).

## Doodle

Represents a single doodle stored in Supabase.

```swift
struct Doodle: Identifiable, Codable, Equatable {
    let id: String              // UUID
    let conversationId: String
    let senderId: String
    let imageUrl: URL
    let createdAt: Date
}
```

We can also extend with UI-only properties:

```swift
extension Doodle {
    var isFromCurrentUser: Bool {
        senderId == CurrentUser.shared.id
    }
}
```

## User

For v1, we can represent the user minimally:

```swift
struct User {
    let id: String      // stable per device
    let displayName: String
}
```

`id` can initially be generated and persisted in `UserDefaults` if we don't want to do full auth yet.


