class BookingSearchPayload {
  final String propertyCode;
  final String startDate;
  final String endDate;
  final String promocode;
  final Guests guests;
  final String? countryCode;
  final String? deviceType;

  BookingSearchPayload({
    required this.propertyCode,
    required this.startDate,
    required this.endDate,
    this.promocode = '',
    required this.guests,
    this.countryCode,
    this.deviceType,
  });

  factory BookingSearchPayload.defaultPayload() {
    final now = DateTime.now();
    return BookingSearchPayload(
      propertyCode: '',
      startDate: now.add(const Duration(days: 1)).toIso8601String().split('T')[0],
      endDate: now.add(const Duration(days: 2)).toIso8601String().split('T')[0],
      promocode: '',
      guests: Guests.defaultGuests(),   );
  }

  factory BookingSearchPayload.fromJson(Map<String, dynamic> json) {
    return BookingSearchPayload(
      propertyCode: json['propertyCode'] as String? ?? '',
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      promocode: json['promocode'] as String? ?? '',
      countryCode: json['countryCode'] as String?,
      deviceType: json['deviceType'] as String?,
      guests: Guests.fromJson(json['guests'] as Map<String, dynamic>? ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'propertyCode': propertyCode,
      'startDate': startDate,
      'endDate': endDate,
      'promocode': promocode,
      'guests': guests.toJson(),
      if (countryCode != null) 'countryCode': countryCode,
      if (deviceType != null) 'deviceType': deviceType,
    };
  }
}

class Guests {
  final int adults;
  final int children;
  final int rooms;
  final List<RoomGuest> roomsArray;

  Guests({
    required this.adults,
    required this.children,
    required this.rooms,
    required this.roomsArray,
  });

  factory Guests.defaultGuests() {
    return Guests(
      adults: 1,
      children: 0,
      rooms: 1,
      roomsArray: [RoomGuest.defaultRoomGuest()],
    );
  }

  factory Guests.fromJson(Map<String, dynamic> json) {
    final roomsArray = <RoomGuest>[];
    if (json['roomsArray'] is List) {
      for (final item in json['roomsArray'] as List) {
        if (item is Map<String, dynamic>) {
          roomsArray.add(RoomGuest.fromJson(item));
        }
      }
    }

    return Guests(
      adults: json['adults'] as int? ?? 1,
      children: json['children'] as int? ?? 0,
      rooms: json['rooms'] as int? ?? 1,
      roomsArray: roomsArray,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'adults': adults,
      'children': children,
      'rooms': rooms,
      'roomsArray': roomsArray.map((item) => item.toJson()).toList(),
    };
  }
}

class RoomGuest {
  final int adults;
  final int children;
  final List<int> childAges;

  RoomGuest({
    required this.adults,
    required this.children,
    required this.childAges,
  });

  factory RoomGuest.defaultRoomGuest() {
    return RoomGuest(adults: 1, children: 0, childAges: <int>[]);
  }

  factory RoomGuest.fromJson(Map<String, dynamic> json) {
    return RoomGuest(
      adults: json['adults'] as int? ?? 1,
      children: json['children'] as int? ?? 0,
      childAges: (json['childAges'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          <int>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'adults': adults,
      'children': children,
      'childAges': childAges,
    };
  }
}
