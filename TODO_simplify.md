# TODO: Simplify App to Home + Room + Booking Flow

## Status: ✅ COMPLETED

## Changes Made

### 1. ✅ New Home Page (`lib/ui/home_screen/hotels_home_page.dart`)
- Loads `config.json` and displays group header + child hotels list
- Each hotel card shows: hero image, name, property code, address, logo
- "Book Now" button sets selected hotel + search payload with property code
- Navigates to `/rooms` (RoomScreen)

### 2. ✅ Simplified Routes (`lib/group/utils/app_routes.dart`)
- `/` → HotelsHomePage (new home)
- `/rooms` → RoomScreen
- `/room-details` → RoomDetailsScreen
- Removed all other routes (about, contact, profile, promotions, facilities, login, etc.)

### 3. ✅ Updated Main Entry (`lib/main.dart`)
- `initialRoute` set to `AppRoutes.home` (`/`)

### 4. ✅ Verified Existing Screens
- `RoomScreen` — fetches rooms via API using propertyCode from HotelController / AppSearchController
- `RoomDetailsScreen` — shows room details, loyalty card, rate plans, navigates to BookingPage
- `BookingPage` (booking_page_new.dart) — guest form, price summary, proceeds to PaymentPage
- `AddonsScreen` — references `/rooms` (still exists)
- `SearchWidget` — references `/rooms` (still exists)
- `RoomsListWidget` — references `/room-details` (still exists)

## App Flow
```
HotelsHomePage (pick hotel) → RoomScreen (search & select room) → RoomDetailsScreen → BookingPage → PaymentPage
```

## Files Modified
- `lib/ui/home_screen/hotels_home_page.dart` (new)
- `lib/group/utils/app_routes.dart`
- `lib/main.dart`

