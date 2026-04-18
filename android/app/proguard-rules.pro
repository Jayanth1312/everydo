# Isar ProGuard Rules
# Keeps the Isar native classes from being stripped or renamed by R8
-keep class io.isar.** { *; }
-keep class * extends io.isar.IsarLink { *; }
-keep class * extends io.isar.IsarLinks { *; }
-keep class * extends io.isar.IsarCollection { *; }

# Flutter Local Notifications ProGuard Rules
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Project specific models used with Isar
-keep class com.example.everydo.models.** { *; }

# Keep Activity Aliases for Dynamic App Icons
-keep class com.example.everydo.MainActivity { *; }
-keep class com.example.everydo.DefaultIcon { *; }
-keep class com.example.everydo.IconAzure { *; }
-keep class com.example.everydo.IconTeal { *; }
-keep class com.example.everydo.IconSakura { *; }
-keep class com.example.everydo.IconStone { *; }
-keep class com.example.everydo.IconPeach { *; }
