import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const prayerChannel = MethodChannel('salawati/prayers');

bool get supportsPrayerChannel =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
