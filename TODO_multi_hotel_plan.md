# Multi-Hotel & Multi-Group Architecture Plan

## Information Gathered
- `hotels_data.dart` currently has only 2 hotels and 1 group with hardcoded data
- `HotelsHomePage` currently shows only the first group's hotels flatly via `_onBookNow()` which navigates to `AppRoutes.rooms`
- `HotelController` manages `selectedHotel` (raw map) and `selectedHotelTyped` (HotelData)
- `AppRoutes` has `/`, `/rooms`, `/room-details`
- `RoomScreen` loads rooms based on `HotelController.selectedHotel` and `AppSearchController.searchPayload`
- Assets available: `assets/royal.jpg`, `assets/royal0.png`, `assets/images/home_bg.jpg`, etc.

## Plan

### Step 1: Expand `lib/data/hotels_data.dart`
- Add 8+ new diverse hotels (standalone + group members)
- Add 3 hotel groups total (Royal Continental, Palm Hospitality, Marina Luxury)
- Add helper functions: `getStandaloneHotels()`, `hotelByCode()`
- Use reliable Unsplash/placeholder image URLs mixed with local assets

### Step 2: Create `lib/ui/home/group_detail_page.dart`
- Show group hero image, name, subtitle, logo
- List child hotels as cards in a grid/list
- Each child hotel card: image, name, address, amenities, "Explore" button
- Clicking "Explore" on child → sets `HotelController` + navigates to `/rooms`
- Include a back button

### Step 3: Rewrite `lib/ui/home/hotels_home_page.dart`
- Show a beautiful hero section
- Show "Hotel Groups" section with horizontal scrollable cards
  - Group card: hero image overlay, group name, property count, "Explore Group" button
  - Click → `/group-detail` with group data
- Show "Our Hotels" section with vertical list cards
  - Hotel card (same design as current but with "Explore" button)
  - Click → sets controller + navigates to `/rooms`

### Step 4: Update `lib/utils/app_routes.dart`
- Add `AppRoutes.groupDetail = '/group-detail'`
- Add `GetPage` for `GroupDetailPage`

### Step 5: Update `lib/ui/rooms/search_widget.dart` (if needed)
- Make sure `childHotels` is populated correctly when coming from any hotel or group child hotel

## Dependent Files
- `lib/data/hotels_data.dart`
- `lib/ui/home/hotels_home_page.dart` (major rewrite)
- `lib/ui/home/group_detail_page.dart` (new file)
- `lib/utils/app_routes.dart`
- `lib/ui/rooms/room_screen.dart` (minor — navigation compatibility)

## Follow-up Steps
- Hot reload and verify all cards render
- Tap group → verify group detail shows child hotels
- Tap hotel "Explore" → verify room screen loads
- Tap child hotel in group → verify room screen loads

