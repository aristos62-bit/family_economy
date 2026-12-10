# ============================================================
# AUD-026 — R8 keep rules (μόνο το αποδεδειγμένο)
# ============================================================
# Το flutter_local_notifications 18.0.1 χρησιμοποιεί Gson 2.8.9
# (android/build.gradle:48) για να γράψει τα scheduled notifications ως JSON
# στο SharedPreferences (FlutterLocalNotificationsPlugin.java:501-522).
# Το RuntimeTypeAdapterFactory αποθηκεύει το όνομα της κλάσης ως label μέσα
# στο JSON (FlutterLocalNotificationsPlugin.java:483-499,
# RuntimeTypeAdapterFactory.java:237-258). Χωρίς το keep, μετά από
# MY_PACKAGE_REPLACED (AndroidManifest.xml:50) το cache της 2.4.11 δεν
# διαβάζεται και οι προγραμματισμένες ειδοποιήσεις χάνονται.
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# R8 9.3.16: όταν η superclass TypeToken μετονομάζεται, το class signature
# της anonymous subclass γράφεται ως raw (π.χ. "Le02;") και το Gson πετάει
# "TypeToken must be created with a type argument". Με το keep, το signature
# διατηρεί το <NotificationDetails> και το decoding των scheduled notifications
# δουλεύει (device test 2.4.12+52, Γ1).
-keep class com.google.gson.reflect.TypeToken { *; }
