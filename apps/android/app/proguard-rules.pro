# Sparrow Expenses ProGuard Rules

# Keep Kotlin Serialization
-keepattributes *Annotation*, InnerClasses
-dontnote kotlinx.serialization.AnnotationsKt

-keepclassmembers class kotlinx.serialization.json.** {
    *** Companion;
}
-keepclasseswithmembers class kotlinx.serialization.json.** {
    kotlinx.serialization.KSerializer serializer(...);
}

# Keep data classes used with Kotlin Serialization
-keep,includedescriptorclasses class com.sparrow.expenses.data.remote.**$$serializer { *; }
-keepclassmembers class com.sparrow.expenses.data.remote.** {
    *** Companion;
}
-keepclasseswithmembers class com.sparrow.expenses.data.remote.** {
    kotlinx.serialization.KSerializer serializer(...);
}

-keep,includedescriptorclasses class com.sparrow.expenses.domain.model.**$$serializer { *; }
-keepclassmembers class com.sparrow.expenses.domain.model.** {
    *** Companion;
}
-keepclasseswithmembers class com.sparrow.expenses.domain.model.** {
    kotlinx.serialization.KSerializer serializer(...);
}

# Keep Retrofit
-keepattributes Signature, Exceptions
-keepclassmembers,allowshrinking,allowobfuscation interface * {
    @retrofit2.http.* <methods>;
}
-dontwarn javax.annotation.**
-dontwarn kotlin.Unit
-dontwarn retrofit2.KotlinExtensions
-dontwarn retrofit2.KotlinExtensions$*

# Keep OkHttp
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**

# Keep Hilt
-dontwarn dagger.hilt.**
