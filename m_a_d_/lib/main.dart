import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:m_a_d_/screens/home_screen.dart';
void main() {
  runApp(const MaterialApp(
    title: 'M.A.D',
    debugShowCheckedModeBanner: false,
    locale: Locale('es', 'CL'),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: [Locale('es', 'CL')],
    home: HomeScreen(),
  ));
}
