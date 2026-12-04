String? _inMemoryVerifier;

String getOAuthRedirectUri() => 'richtrieve://auth/callback';

void saveCodeVerifier(String verifier) {
  _inMemoryVerifier = verifier;
}

String? takeCodeVerifier() {
  final v = _inMemoryVerifier;
  _inMemoryVerifier = null;
  return v;
}

bool launchOAuthUrl(String authUrl) => false;

String? readOAuthCodeFromUrl() => null;

String? readOAuthErrorFromUrl() => null;

void clearOAuthParamsFromUrl() {}
