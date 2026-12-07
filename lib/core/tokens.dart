import 'package:flutter/material.dart';

/// 「EXAM」设计令牌 —— 宣纸朱砂
/// 比例遵循 70/20/5/3：纸 70%、墨 20%、竹青 5%、朱砂 3%、金 2%
class JColor {
  static const paper = Color(0xFFFAF6EA);
  static const paperDeep = Color(0xFFF2EBDC);
  static const paperCard = Color(0xFFFFFCF4);
  static const ink = Color(0xFF262420);
  static const ink2 = Color(0xFF5C554A);
  static const ink3 = Color(0xFF746B5C);
  static const ink4 = Color(0xFF9A9080);
  static const line = Color(0x1F262420);
  static const lineStrong = Color(0x3D262420);
  static const verm = Color(0xFFA93B2F);
  static const vermDark = Color(0xFF86281F);
  static const vermSoft = Color(0xFFF4E3DD);
  static const bamboo = Color(0xFF3F6B52);
  static const bambooSoft = Color(0xFFE4EDE4);
  static const gold = Color(0xFFA98545);
  static const goldSoft = Color(0xFFF3EAD8);
  static const white = Color(0xFFFFFDF7);
}

class JSpace {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
  static const x7 = 32.0;
  static const x8 = 40.0;
  static const x9 = 48.0;
  static const x10 = 64.0;
}

class JRadius {
  static const xs = 2.0;
  static const sm = 4.0;
  static const md = 6.0;
  static const lg = 10.0;
}

class JText {
  static const serif = 'NotoSerifSC';
  static const sans = 'NotoSansSC';

  static TextStyle serifStyle({
    double size = 17,
    FontWeight weight = FontWeight.w400,
    Color color = JColor.ink,
    double? height,
    double letterSpacing = 0.2,
  }) {
    return TextStyle(
      fontFamily: serif,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle sansStyle({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = JColor.ink2,
    double? height,
    double letterSpacing = 0.1,
  }) {
    return TextStyle(
      fontFamily: sans,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle get display => serifStyle(size: 44, weight: FontWeight.w600, height: 1.12, letterSpacing: 2);
  static TextStyle get h1 => serifStyle(size: 28, weight: FontWeight.w600, height: 1.3, letterSpacing: 0.6);
  static TextStyle get h2 => serifStyle(size: 22, weight: FontWeight.w600, height: 1.35, letterSpacing: 0.4);
  static TextStyle get h3 => serifStyle(size: 18, weight: FontWeight.w600, height: 1.4, letterSpacing: 0.3);
  static TextStyle get stem => serifStyle(size: 17.5, height: 1.85, letterSpacing: 0.25);
  static TextStyle get body => sansStyle(size: 15, height: 1.7, color: JColor.ink2);
  static TextStyle get caption => sansStyle(size: 13, height: 1.5, color: JColor.ink3, letterSpacing: 0.2);
  static TextStyle get label => sansStyle(size: 13, weight: FontWeight.w500, color: JColor.ink2, letterSpacing: 0.4);
  static TextStyle get number => serifStyle(size: 30, weight: FontWeight.w600, height: 1.1, letterSpacing: 0.5);
}
