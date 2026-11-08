/// Developer-only switches, compile-time and OFF in every store and tester build (tool/build_release.ps1 never passes them).
/// `flutter run --dart-define=DEV_TOOLS=true` shows the developer tools of Settings (unlock everything).
const bool kDevTools = bool.fromEnvironment('DEV_TOOLS');
