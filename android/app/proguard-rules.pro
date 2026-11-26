# Les rappels programmés sont enregistrés sur le téléphone, puis relus (au redémarrage aussi) :
# le plugin les relit par leurs noms de classes, qui doivent donc rester tels quels.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
-dontwarn sun.misc.**

# Flutter cite des parties de Google Play que le jeu n'utilise pas (le téléchargement par morceaux).
-dontwarn com.google.android.play.core.**
