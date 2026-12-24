# Ignore compile-time annotation processor references pulled in transitively
# by AutoValue / JavaPoet (not present in the Android runtime).
-dontwarn javax.lang.model.**
-dontwarn autovalue.shaded.com.squareup.javapoet.**
-dontwarn com.google.auto.value.processor.**
