import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nasabah_resik/services/api_service.dart';
import 'package:url_launcher/url_launcher.dart';

part 'shared/app_theme.dart';
part 'app/app_shell.dart';
part 'pages/profile_page.dart';
part 'pages/activity_pages.dart';
part 'pages/notifikasi_page.dart';
part 'pages/setor_page.dart';
part 'pages/home_page.dart';
part 'pages/chat_page.dart';
part 'pages/tukar_saldo_page.dart';
part 'pages/auth_pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.loadSavedBaseUrl();
  runApp(const ResikApp());
}
