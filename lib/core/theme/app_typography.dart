import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography {
  AppTypography._();

  // Font Sizes
  static const double displayLargeSize = 52;
  static const double displayMediumSize = 46;
  static const double displaySmallSize = 41;
  static const double heading1Size = 36;
  static const double heading2Size = 32;
  static const double heading3Size = 29;
  static const double heading4Size = 26;
  static const double heading5Size = 23;
  static const double heading6Size = 20;
  static const double subtitleSize = 18;
  static const double bodySize = 16;
  static const double captionSize = 14;
  static const double labelSize = 13;
  static const double taglineSize = 11;

  // Base TextStyles explicitly using Google Sans (cached statically)
  static final TextStyle displayLarge = GoogleFonts.googleSans(
    fontSize: displayLargeSize,
    fontWeight: FontWeight.bold,
  );

  static final TextStyle displayMedium = GoogleFonts.googleSans(
    fontSize: displayMediumSize,
    fontWeight: FontWeight.bold,
  );

  static final TextStyle displaySmall = GoogleFonts.googleSans(
    fontSize: displaySmallSize,
    fontWeight: FontWeight.bold,
  );

  static final TextStyle heading1 = GoogleFonts.googleSans(
    fontSize: heading1Size,
    fontWeight: FontWeight.bold,
  );

  static final TextStyle heading2 = GoogleFonts.googleSans(
    fontSize: heading2Size,
    fontWeight: FontWeight.bold,
  );

  static final TextStyle heading3 = GoogleFonts.googleSans(
    fontSize: heading3Size,
    fontWeight: FontWeight.w600,
  );

  static final TextStyle heading4 = GoogleFonts.googleSans(
    fontSize: heading4Size,
    fontWeight: FontWeight.w600,
  );

  static final TextStyle heading5 = GoogleFonts.googleSans(
    fontSize: heading5Size,
    fontWeight: FontWeight.w600,
  );

  static final TextStyle heading6 = GoogleFonts.googleSans(
    fontSize: heading6Size,
    fontWeight: FontWeight.w600,
  );

  static final TextStyle subtitle = GoogleFonts.googleSans(
    fontSize: subtitleSize,
    fontWeight: FontWeight.w500,
  );

  static final TextStyle body = GoogleFonts.googleSans(
    fontSize: bodySize,
    fontWeight: FontWeight.normal,
  );

  static final TextStyle caption = GoogleFonts.googleSans(
    fontSize: captionSize,
    fontWeight: FontWeight.normal,
  );

  static final TextStyle label = GoogleFonts.googleSans(
    fontSize: labelSize,
    fontWeight: FontWeight.w500,
  );

  static final TextStyle tagline = GoogleFonts.googleSans(
    fontSize: taglineSize,
    fontWeight: FontWeight.normal,
  );
}
