abstract class NetworkInfo {
  Future<bool> get isConnected;
}

class SimpleNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async {
    // Basic connectivity check placeholder
    return true;
  }
}
