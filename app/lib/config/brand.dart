import 'package:flutter/material.dart';

/// Everything that identifies this app, as opposed to the LocalSend project it is based on.
abstract final class Brand {
  static const appName = 'BeamDrop';
  static const publisher = 'Zorbit Technology';
  static const homepage = 'https://www.zorbittechnology.com.ng';

  /// Whether users can donate through the app store.
  /// When turning this on, also remove the `tools:node="remove"` of the BILLING permission
  /// in AndroidManifest.xml and mention donations in the privacy policy and the store listing.
  static const donationsEnabled = false;

  /// Seed of the default color scheme.
  static const seedColor = Color(0xFFFF6240);

  static const upstreamName = 'LocalSend';
  static const upstreamAuthor = 'Tien Nam Do';
  static const upstreamRepository = 'https://github.com/localsend/localsend';
}
