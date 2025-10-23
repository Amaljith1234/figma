import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class NetworkUtils {
  static const String BASE_URL = "https://frijo.noviindus.in/api/";


  static const String OTP_VERIFIED = "otp_verified";

  static const String CATEGORY_LIST = "category_list";

  static const String HOME = "home";

  static const String MY_FEED_POST = "my_feed";

  static const String MY_FEED_GET = "my_feed";



  static String? token;


  static String getUrl(String endpoint) {
    return "$BASE_URL$endpoint";
  }


  static Map<String, String> getHeaders({bool includeAuth = false}) {
    final headers = {
      "Content-Type": "application/json",
    };

    if (includeAuth && token != null) {
      headers["Authorization"] = "Bearer $token";
    }

    return headers;
  }



}
