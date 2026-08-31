# Flutter Wrapper ProGuard Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# DayFlow Application
-keep class com.kcib.dayflow.** { *; }

# Sqflite Plugin
-keep class com.tekartik.sqflite.** { *; }

# Share Plus & File Picker Plugins
-keep class dev.fluttercommunity.plus.share.** { *; }
-keep class com.mr.flutter.plugin.filepicker.** { *; }

# Flutter Embedder Warnings Suppression
-dontwarn io.flutter.embedding.**
-dontwarn com.tekartik.sqflite.**
-dontwarn dev.fluttercommunity.plus.share.**
-dontwarn com.mr.flutter.plugin.filepicker.**
