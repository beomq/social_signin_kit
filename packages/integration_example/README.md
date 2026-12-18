# Combined consumer

[sign_in_actions.dart](lib/sign_in_actions.dart) shows how to pass a provider's
result to Firebase or Supabase. Copy only the functions your app needs.
[Installation and setup](../README.md) cover initialization and sign-in state.

- `googleWithFirebase` and `googleWithSupabase` target native sign-in.
- `appleWithFirebase` and `appleWithSupabase` demonstrate iOS credential exchange.
- `kakaoWithFirebase` and `naverWithFirebase` accept an app-supplied server
  request. The server verifies the credential before issuing a custom token.

Pass `isCurrent` to each function. For example, when the screen owns a request,
capture its ID on tap and pass `isCurrent: () => mounted && id == activeId`.
Invalidate that ID on cancellation, logout or account change. An obsolete
result returns `null` before the next server or SDK call. Serialize changes to
the shared session in the app's auth service. These checks cannot cancel an
exchange already sent to Firebase or Supabase.

This is a compilation and test fixture. It uses package paths inside this
checkout, declares all six modules to catch conflicts, and contains no project
keys. From this directory run `fvm flutter pub get`, `fvm flutter analyze` and
`fvm flutter test`. Tests stub provider responses and backend calls. The catalog
test also checks the selector against the UI package's provider metadata.
For an interactive, credential-free gallery, run the [Flutter example](../../example).
