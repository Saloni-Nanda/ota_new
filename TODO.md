# TODO

## Implement shared hotel search behavior across pages
- [ ] Update `lib/ui/home/hotels_list_page.dart` to use the shared `HotelSearchBar` everywhere:
  - [ ] Provide `onGetSuggestions` (calls API autocomplete cities)
  - [ ] Provide `onGetLatest` (shows recent searches for list page)
  - [ ] On submit + suggestion tap: save searched city to list-page latest searches (`fromHomePage:false`)
  - [ ] Update `_cityFilter` and `_filters.city` when user searches a different city (remove “fixed city”)
  - [ ] Ensure filter sheet apply/clear still behaves correctly with city filter.
- [ ] Run `flutter analyze` and perform a quick manual test of city switching + recent search dropdown.

