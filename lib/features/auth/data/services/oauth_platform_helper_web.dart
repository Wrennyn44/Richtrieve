import 'package:web/web.dart' as web;

const _verifierKey = 'insforge_pkce_verifier';

String getOAuthRedirectUri() => '${Uri.base.origin}/login';

void saveCodeVerifier(String verifier) {
  web.window.sessionStorage.setItem(_verifierKey, verifier);
}

String? takeCodeVerifier() {
  final verifier = web.window.sessionStorage.getItem(_verifierKey);
  if (verifier != null) {
    web.window.sessionStorage.removeItem(_verifierKey);
  }
  return verifier;
}

bool launchOAuthUrl(String authUrl) {
  web.window.location.href = authUrl;
  return true;
}

String? readOAuthCodeFromUrl() => Uri.base.queryParameters['insforge_code'];

void clearOAuthParamsFromUrl() {
  web.window.history.replaceState(null, '', '/login');
}
