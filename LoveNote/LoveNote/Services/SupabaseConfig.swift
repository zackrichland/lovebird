import Foundation
import Combine
import Supabase

enum SupabaseConfig {
    static let url = URL(string: "https://cxzmirqnogklqzeufjvl.supabase.co")!
    static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN4em1pcnFub2drbHF6ZXVmanZsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ2OTE1OTQsImV4cCI6MjA4MDI2NzU5NH0.i3-a2Czqh9aqrzsb4BD8g9H37JBL6k7s8lSimK-myhg"
    
    static let client = SupabaseClient(
        supabaseURL: url,
        supabaseKey: anonKey
    )
}

