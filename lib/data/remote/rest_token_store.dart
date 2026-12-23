import '../../features/notifications/push_service.dart';
import 'rest_api_client.dart';

class RestTokenStore implements TokenStore {
  RestTokenStore({required this.api, required this.deviceId});

  final RestApiClient api;
  final Future<String> Function() deviceId;

  @override
  Future<void> addToken(String uid, String token) async {
    await api.post('device-tokens', {
      'token': token,
      'deviceId': await deviceId(),
    });
  }

  @override
  Future<void> removeToken(String uid, String token) async {
    await api.delete('device-tokens/${Uri.encodeComponent(token)}');
  }
}
