# Flutter embedding is covered by the Flutter Gradle plugin's own rules.
# Google Mobile Ads / UMP ship consumer ProGuard rules; these are belt-and-braces.
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-keep class com.google.android.ump.** { *; }
-dontwarn com.google.android.gms.**

# Flutter references Play Core classes for deferred components, which this app does not use.
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**
