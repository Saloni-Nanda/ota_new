import 'package:royalcontinent/models/chat_message.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/booking_model.dart';
class HiveService {
  static const String _bookingBox = 'bookings';
  static const String _chatBox = 'chat_messages'; // new box name

  late Box<BookingModel> _bookingBoxInstance;
  late Box<ChatMessage> _chatBoxInstance;
  Future<void> init() async {
    // Avoid re-register / re-open issues during hot restart.
    // If boxes are already open, reuse them.
    try {
      if (Hive.isBoxOpen(_bookingBox)) {
        _bookingBoxInstance = Hive.box<BookingModel>(_bookingBox);
      } else {
        _bookingBoxInstance = await Hive.openBox<BookingModel>(_bookingBox);
      }

      if (Hive.isBoxOpen(_chatBox)) {
        _chatBoxInstance = Hive.box<ChatMessage>(_chatBox);
      } else {
        _chatBoxInstance = await Hive.openBox<ChatMessage>(_chatBox);
      }
    } catch (e, stack) {
      // Keep original behavior but without noisy prints.
      // ignore: avoid_print
      print('Failed to open Hive boxes: $e');
      // ignore: avoid_print
      print(stack);
      rethrow;
    }
  }

  Future<void> saveBooking(Map<String, dynamic> response) async {
    if (response['success'] == true) {
      final booking = BookingModel.fromJson(response);
      await _bookingBoxInstance.put(booking.id, booking);
    }
  }

  List<BookingModel> getAllBookings() {
    return _bookingBoxInstance.values.toList();
  }

  List<BookingModel> getBookingsSortedByDate() {
    final bookings = getAllBookings();
    bookings.sort((a, b) => b.checkInDate.compareTo(a.checkInDate));
    return bookings;
  }

  BookingModel? getBookingById(String id) {
    return _bookingBoxInstance.get(id);
  }

  Future<void> deleteBooking(String id) async {
    await _bookingBoxInstance.delete(id);
  }

  Future<void> clearAllBookings() async {
    await _bookingBoxInstance.clear();
  }

  Future<void> close() async {
    await _bookingBoxInstance.close();
    await _chatBoxInstance.close();
  }

  // ── New: Chat message methods ──

  // In HiveService class

  Future<void> addChatMessage(ChatMessage message) async {
    // Hive will assign the next available integer key automatically
    await _chatBoxInstance.add(message);
  }

  List<ChatMessage> getAllChatMessages() {
    // Hive boxes with integer keys keep insertion order by default
    return _chatBoxInstance.values.toList();
    // → messages will appear in the order they were added
  }

  Future<void> clearChatHistory() async {
    await _chatBoxInstance.clear();
  }
}
