/// Konfigurasi koneksi Supabase.
///
/// Nilai bisa diisi langsung di sini, atau dikirim saat build:
///   flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// Jika kosong, aplikasi tetap berjalan penuh dalam mode offline (sqflite).
class AppConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://vlwijaoctimvetolmzjt.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZsd2lqYW9jdGltdmV0b2xtemp0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc4NTE0OTgsImV4cCI6MjExMzQyNzQ5OH0.NT87THNzezmn8uMunhxQIPM7aTT4rU-GT-2GLHfvQXQ',
  );

  static const String storageBucket = 'product-images';

  static bool get cloudConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
