// Copy just the functions you need into the app's authentication service.
// Initialize the selected SDKs once before enabling the buttons.
import 'package:social_signin_kit_apple/social_signin_kit_apple.dart';
import 'package:social_signin_kit_firebase/social_signin_kit_firebase.dart';
import 'package:social_signin_kit_google/social_signin_kit_google.dart';
import 'package:social_signin_kit_kakao/social_signin_kit_kakao.dart';
import 'package:social_signin_kit_naver/social_signin_kit_naver.dart';
import 'package:social_signin_kit_supabase/social_signin_kit_supabase.dart';

/// Android/iOS. For Firebase on web use firebase.signInWithGooglePopup().
Future<UserCredential?> googleWithFirebase(
  FirebaseSignInAdapter firebase,
) async {
  final google = await GoogleSignInAdapter().signIn();
  if (google == null) return null;
  return firebase.signInWithGoogleIdToken(google.idToken);
}

/// iOS. For Firebase's managed flow use firebase.signInWithApple() by itself.
Future<UserCredential?> appleWithFirebase(
  FirebaseSignInAdapter firebase,
) async {
  final apple = await const AppleSignInAdapter().signIn(
    scopes: [AppleIDAuthorizationScopes.fullName],
  );
  if (apple == null) return null;
  return firebase.signInWithAppleIdToken(
    idToken: apple.idToken,
    rawNonce: apple.rawNonce,
    givenName: apple.givenName,
    familyName: apple.familyName,
  );
}

/// The app supplies an HTTPS request to its server. Verify the provider,
/// resolve the member, and mint a Firebase custom token on that server.
typedef RequestCustomToken = Future<String> Function(String accessToken);

Future<UserCredential?> kakaoWithFirebase(
  FirebaseSignInAdapter firebase,
  RequestCustomToken requestKakaoToken,
) async {
  final kakao = await KakaoSignInAdapter().signIn();
  if (kakao == null) return null;
  final customToken = await requestKakaoToken(kakao.accessToken);
  return firebase.signInWithCustomToken(customToken);
}

Future<UserCredential?> naverWithFirebase(
  FirebaseSignInAdapter firebase,
  RequestCustomToken requestNaverToken,
) async {
  final naver = await const NaverSignInAdapter().signIn();
  if (naver == null) return null;
  final customToken = await requestNaverToken(naver.accessToken);
  return firebase.signInWithCustomToken(customToken);
}

/// Android/iOS. Request the access token only for this exchange.
Future<Session?> googleWithSupabase(SupabaseSignInAdapter supabase) async {
  final google = await GoogleSignInAdapter().signIn(
    accessTokenScopes: ['openid'],
  );
  if (google == null) return null;
  final accessToken = google.accessToken;
  if (accessToken == null) throw StateError('Google access was not granted.');
  return supabase.signInWithGoogleIdToken(
    idToken: google.idToken,
    accessToken: accessToken,
  );
}

/// iOS. Keep the raw nonce paired with this identity token.
Future<Session?> appleWithSupabase(SupabaseSignInAdapter supabase) async {
  final apple = await const AppleSignInAdapter().signIn();
  if (apple == null) return null;
  return supabase.signInWithAppleIdToken(
    idToken: apple.idToken,
    rawNonce: apple.rawNonce,
  );
}
