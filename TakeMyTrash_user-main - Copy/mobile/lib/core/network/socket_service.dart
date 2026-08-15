typedef EventCallback = void Function(dynamic data);

class SocketService {
  static bool _connected = false;
  static final Map<String, List<EventCallback>> _listeners = {};

  static bool get isConnected => _connected;

  static Future<void> connect() async {
    _connected = true;
    print('Mock Socket connected (Standalone Mode)');
  }

  static void disconnect() {
    _connected = false;
    _listeners.clear();
    print('Mock Socket disconnected');
  }

  static void joinBookingRoom(String bookingId) {
    print('Joined mock booking room: $bookingId');
  }

  static void leaveBookingRoom(String bookingId) {
    print('Left mock booking room: $bookingId');
  }

  static void on(String event, EventCallback callback) {
    _listeners.putIfAbsent(event, () => []).add(callback);
  }

  static void off(String event) {
    _listeners.remove(event);
  }

  static void emit(String event, dynamic data) {
    if (_listeners.containsKey(event)) {
      for (final callback in List.from(_listeners[event]!)) {
        callback(data);
      }
    }
  }

  static void simulateEvent(String event, dynamic data) {
    emit(event, data);
  }
}

