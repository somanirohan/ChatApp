import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/chat_message.dart';

enum NearbyState { idle, advertising, discovering, connected }

class NearbyService extends ChangeNotifier {
  final Nearby _nearby = Nearby();
  final String serviceId = 'com.nearbychat.app';

  String _userName = 'User';
  String _userId = '';
  NearbyState _state = NearbyState.idle;
  bool _isAdvertising = false;
  bool _isDiscovering = false;

  final Map<String, DiscoveredDevice> _devices = {};
  final Map<String, List<ChatMessage>> _conversations = {};
  String? _activeConversationId;

  // Streams
  final StreamController<DiscoveredDevice> _deviceFoundController =
  StreamController.broadcast();
  final StreamController<String> _deviceLostController =
  StreamController.broadcast();
  final StreamController<ChatMessage> _messageController =
  StreamController.broadcast();
  final StreamController<String> _connectionController =
  StreamController.broadcast();

  Stream<DiscoveredDevice> get onDeviceFound => _deviceFoundController.stream;
  Stream<String> get onDeviceLost => _deviceLostController.stream;
  Stream<ChatMessage> get onMessage => _messageController.stream;
  Stream<String> get onConnectionChange => _connectionController.stream;

  String get userName => _userName;
  String get userId => _userId;
  NearbyState get state => _state;
  bool get isAdvertising => _isAdvertising;
  bool get isDiscovering => _isDiscovering;
  Map<String, DiscoveredDevice> get devices => Map.unmodifiable(_devices);
  List<DiscoveredDevice> get connectedDevices =>
      _devices.values.where((d) => d.isConnected).toList();
  List<DiscoveredDevice> get discoveredDevices => _devices.values.toList();

  List<ChatMessage> getConversation(String endpointId) =>
      _conversations[endpointId] ?? [];

  String? get activeConversationId => _activeConversationId;
  set activeConversationId(String? id) {
    _activeConversationId = id;
    notifyListeners();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('userId') ?? const Uuid().v4();
    _userName = prefs.getString('userName') ?? 'User_${_userId.substring(0, 6)}';
    await prefs.setString('userId', _userId);
    await prefs.setString('userName', _userName);
    notifyListeners();
  }

  Future<void> setUserName(String name) async {
    _userName = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', name);
    notifyListeners();
  }

  Future<bool> requestPermissions() async {
    final permissions = await [
      Permission.bluetooth,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.locationWhenInUse,
      Permission.nearbyWifiDevices,
    ].request();
    return permissions.values.every((s) => s.isGranted);
  }

  Future<void> startAdvertising() async {
    if (_isAdvertising) return;
    try {
      await _nearby.startAdvertising(
        _userName,
        Strategy.P2P_CLUSTER,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
        serviceId: serviceId,
      );
      _isAdvertising = true;
      _state = NearbyState.advertising;
      notifyListeners();
    } catch (e) {
      debugPrint('startAdvertising error: $e');
    }
  }

  Future<void> startDiscovery() async {
    if (_isDiscovering) return;
    try {
      await _nearby.startDiscovery(
        _userName,
        Strategy.P2P_CLUSTER,
        onEndpointFound: (id, name, serviceId) {
          final device = DiscoveredDevice(endpointId: id, endpointName: name);
          _devices[id] = device;
          _deviceFoundController.add(device);
          notifyListeners();
        },
        onEndpointLost: (id) {
          if (id != null) {
            _devices.remove(id);
            _deviceLostController.add(id);
            notifyListeners();
          }
        },
        serviceId: serviceId,
      );
      _isDiscovering = true;
      _state = NearbyState.discovering;
      notifyListeners();
    } catch (e) {
      debugPrint('startDiscovery error: $e');
    }
  }

  Future<void> connectToDevice(String endpointId) async {
    final device = _devices[endpointId];
    if (device == null || device.isConnected) return;
    device.isConnecting = true;
    notifyListeners();
    try {
      await _nearby.requestConnection(
        _userName,
        endpointId,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
      );
    } catch (e) {
      device.isConnecting = false;
      notifyListeners();
      debugPrint('connectToDevice error: $e');
    }
  }

  void _onConnectionInitiated(String id, ConnectionInfo info) {
    _nearby.acceptConnection(
      id,
      onPayLoadRecieved: _onPayloadReceived,
      onPayloadTransferUpdate: (endpointId, update) {},
    );
  }

  void _onConnectionResult(String id, Status status) {
    final device = _devices[id];
    if (status == Status.CONNECTED) {
      if (device != null) {
        device.isConnected = true;
        device.isConnecting = false;
        device.connectedAt = DateTime.now();
      }
      _conversations.putIfAbsent(id, () => []);
      _connectionController.add(id);
    } else {
      if (device != null) {
        device.isConnected = false;
        device.isConnecting = false;
      }
    }
    notifyListeners();
  }

  void _onDisconnected(String id) {
    final device = _devices[id];
    if (device != null) {
      device.isConnected = false;
    }
    _connectionController.add('disconnected:$id');
    notifyListeners();
  }

  void _onPayloadReceived(String endpointId, Payload payload) {
    if (payload.type == PayloadType.BYTES) {
      try {
        final jsonStr = utf8.decode(payload.bytes!);
        final data = jsonDecode(jsonStr) as Map<String, dynamic>;
        final msg = ChatMessage.fromJson(data, isMe: false);
        _conversations.putIfAbsent(endpointId, () => []);
        _conversations[endpointId]!.add(msg);
        _messageController.add(msg);
        notifyListeners();
      } catch (e) {
        debugPrint('payload parse error: $e');
      }
    }
  }

  Future<bool> sendMessage(String endpointId, String content) async {
    if (content.trim().isEmpty) return false;
    final device = _devices[endpointId];
    if (device == null || !device.isConnected) return false;

    final msg = ChatMessage(
      senderId: _userId,
      senderName: _userName,
      content: content.trim(),
      isMe: true,
      status: MessageStatus.sending,
    );

    _conversations.putIfAbsent(endpointId, () => []);
    _conversations[endpointId]!.add(msg);
    notifyListeners();

    try {
      await _nearby.sendBytesPayload(
        endpointId,
        Uint8List.fromList(utf8.encode(jsonEncode(msg.toJson()))),
      );
      msg.status = MessageStatus.sent;
      notifyListeners();
      return true;
    } catch (e) {
      msg.status = MessageStatus.failed;
      notifyListeners();
      debugPrint('sendMessage error: $e');
      return false;
    }
  }

  Future<void> disconnectFromDevice(String endpointId) async {
    await _nearby.disconnectFromEndpoint(endpointId);
    final device = _devices[endpointId];
    if (device != null) device.isConnected = false;
    notifyListeners();
  }

  Future<void> stopAll() async {
    await _nearby.stopAdvertising();
    await _nearby.stopDiscovery();
    await _nearby.stopAllEndpoints();
    _isAdvertising = false;
    _isDiscovering = false;
    _state = NearbyState.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    stopAll();
    _deviceFoundController.close();
    _deviceLostController.close();
    _messageController.close();
    _connectionController.close();
    super.dispose();
  }
}