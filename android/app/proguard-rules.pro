# G15: keep rules for the release build (R8 is on). Flutter's own rules and the consumer rules of google_mobile_ads,
# audioplayers and the other plugins are merged in automatically; these lines only keep what reflection reaches.
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**
