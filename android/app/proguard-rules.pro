# flutter
-keep class io.flutter.plugin.editing.** { *; }
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugins.** { *; }

# dio / okhttp need to keep the interceptor chain via reflection
-keep class com.alamofire.** { *; }
-keep class okhttp3.** { *; }
-keep class okio.** { *; }
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn org.conscrypt.**

# flutter_secure_storage
-keep class com.it_nomads.fluttersecurestorage.** { *; }