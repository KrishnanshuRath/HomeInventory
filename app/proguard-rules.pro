# Keep Room entities & generated classes intact if minifyEnabled is true
-keep class * extends androidx.room.RoomDatabase
-keep @androidx.room.Entity class *
-dontwarn androidx.room.**