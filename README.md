# Qalmasyn

Food that venues didn't sell gets cheaper every 30 minutes until someone picks it up.

Team: Ybyraiym Aktanberdi, Orazymbetov Zhantore

## API

- [Open Food Facts](https://openfoodfacts.github.io/openfoodfacts-server/api/) for product names, brands and photos (search and barcode lookup)
- [Supabase](https://supabase.com/docs/reference/swift/introduction) as the backend for listings and orders

## Swift packages

- [supabase-swift](https://github.com/supabase/supabase-swift) to read and save listings and orders, so an item posted by a venue shows up for buyers

## Setup

1. Create a Supabase project, then run `supabase link --project-ref <ref>` and `supabase db push`
2. Copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig` and put your project URL and anon key there
3. Open `Qalmasyn.xcodeproj` and run

## Who does what

Ybyraiym Aktanberdi:
- project setup, Supabase tables
- Open Food Facts networking with Codable
- Discover list with a custom cell (F2)
- item detail (F5)
- filter and sort, sends data back with a delegate (F4)
- loading, error and empty states (F13–F15)
- onboarding (F1)

Orazymbetov Zhantore:
- target price, sends data back with a closure (F6)
- checkout as a modal (F7)
- pickup code (F8)
- orders (F9)
- profile and impact (F10)
- map (F3)
- venue barcode scan and posting (F11–F12)

Each part lives in its own folder and storyboard, so we don't edit the same files.

## Design

Buyer flow

![Buyer flow](design/buyer-flow.png)

Venue flow

![Venue flow](design/venue-flow.png)

## Screenshots

coming soon
