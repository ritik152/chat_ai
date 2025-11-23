import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'screens/home_screen/my_home_page.dart';
import 'theme_controller.dart';

void main() {
  Get.put(ThemeController());
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();

    return Obx(() {
      return GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: "Chat AI",
        themeMode: themeController.themeMode.value,
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        home: const MyHomePage(title: "Chat AI"),
      );
    });
  }
}