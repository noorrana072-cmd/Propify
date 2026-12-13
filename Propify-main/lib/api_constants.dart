class ApiConstants {
  // ---------------------------------------------------------
  // UNCOMMENT ONE OF THE BASE URLS BELOW DEPENDING ON YOUR ENVIRONMENT
  // ---------------------------------------------------------

  // 1. For Local XAMPP (Android Emulator)
  // static const String baseUrl = "http://10.0.2.2/property/public/";

  // 2. For Local XAMPP (Physical Device / Same Wi-Fi)
  //static const String baseUrl = "http://10.230.9.24:8000/"; // Updated to Current Laptop IP

  // 3. For Live Production Server
  static const String baseUrl = "https://managemyproperty.site/property/public/";

  // Auto-generated API URL
  static const String apiUrl = "${baseUrl}api/";

  // Stripe Publishable Key
  static const String stripePublishableKey = "pk_test_51TtnT1F1h5r8x0p1qV2HRxcLKkUbpcK9VW2SOhwxQnv6sbaiBtWvE583At35l1f6SGClhp0vscQJHiz5ylFkQiIC00KwbB2pgG";
}
