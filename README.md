# Qalmasyn

Food that venues didn't sell gets cheaper every 30 minutes until someone picks it up.
Buyers find food nearby, set the price they want and pick it up with a code.
Venues scan a barcode and post their surplus in seconds.

Team: Ybyraiym Aktanberdi, Orazymbetov Zhantore

## API

- [Open Food Facts](https://openfoodfacts.github.io/openfoodfacts-server/api/) for product names, brands and photos (search and barcode lookup)
- [Supabase](https://supabase.com/docs/reference/swift/introduction) as the backend for listings and orders

## Swift packages

- [supabase-swift](https://github.com/supabase/supabase-swift) to read and save listings and orders, so an item posted by a venue shows up for buyers

Camera, maps and QR codes use system frameworks (AVFoundation, MapKit, Core Image), so no extra packages are needed for them.

## Setup

1. Create a Supabase project, then run `supabase link --project-ref <ref>` and `supabase db push`
2. Copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig` and put your project URL and anon key there
3. Open `Qalmasyn.xcodeproj` and run

Seed times are relative to when the seed was run. To make all listings fresh again (each keeps its own pickup window), run in the Supabase SQL Editor:

```sql
update listings
set pickup_until = now() + (pickup_until - created_at) - interval '30 minutes',
    created_at   = now() - interval '30 minutes';
```

## How it works

- A listing starts at `start_price` and drops by `drop_step` every `drop_every_minutes`, never below `min_price`.
- A buyer can set a target price and see when the listing is expected to reach it.
- Checkout locks the price for 5 minutes and creates an order with a 4-digit pickup code and a QR code.
- A venue scans a barcode, picks the lowest price and the pickup time; the app works out the drop step so the price reaches the minimum by the end of pickup.

## Screenshots

### Buyer

| Onboarding | Discover | Filter & sort | Item detail |
| --- | --- | --- | --- |
| ![](screenshots/01-onboarding.png) | ![](screenshots/02-discover.png) | ![](screenshots/06-filter-sort.png) | ![](screenshots/07-item-detail.png) |

| Target price | Checkout | Pickup code | Map |
| --- | --- | --- | --- |
| ![](screenshots/08-target-price.png) | ![](screenshots/09-checkout.png) | ![](screenshots/10-pickup-code.png) | ![](screenshots/14-map.png) |

| Map venue | Orders | Order history | Profile |
| --- | --- | --- | --- |
| ![](screenshots/15-map-venue.png) | ![](screenshots/11-orders-active.png) | ![](screenshots/12-orders-history.png) | ![](screenshots/16-profile.png) |

### Venue

| Scan barcode | Post surplus |
| --- | --- |
| ![](screenshots/17-scan.png) | ![](screenshots/18-post-surplus.png) |

### Loading, error and empty states

| Discover loading | Discover error | Discover empty | Orders error |
| --- | --- | --- | --- |
| ![](screenshots/03-discover-loading.png) | ![](screenshots/04-discover-error.png) | ![](screenshots/05-discover-empty.png) | ![](screenshots/13-orders-error.png) |

## Who does what

Ybyraiym Aktanberdi:
- project setup, Supabase tables and seed data
- Open Food Facts networking with Codable and CodingKeys
- Discover list with a custom cell (F2)
- item detail (F5)
- filter and sort, sends data back with a custom delegate protocol (F4)
- loading, error and empty states (F13–F15)
- onboarding (F1)

Orazymbetov Zhantore:
- target price, sends data back with a closure (F6)
- checkout as a modal with a price lock timer (F7)
- pickup code with a QR code and slide to confirm (F8)
- orders with Active / History tabs and a custom cell (F9)
- profile and impact stats (F10)
- map with venue markers, MapKit delegate (F3)
- venue barcode scan with AVFoundation and posting (F11–F12)

Each part lives in its own folder and storyboard, so we don't edit the same files.

## Design

Buyer flow

![Buyer flow](design/buyer-flow.png)

Venue flow

![Venue flow](design/venue-flow.png)