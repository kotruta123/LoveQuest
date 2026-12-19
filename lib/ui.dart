import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const ink = Color(0xff36253e);
const rose = Color(0xffb92063);
const blush = Color(0xffffe3ec);
const peach = Color(0xffffead7);
const lilac = Color(0xffebe2ff);
const mint = Color(0xffd3f4e8);
const butter = Color(0xffffefbd);
const sky = Color(0xffdcf0ff);
const palette = [lilac, peach, mint, butter, blush, sky];

const themeAccents = [
  rose,
  Color(0xff7749b8),
  Color(0xff09786a),
  Color(0xffa04a16),
  Color(0xff295bb6),
  Color(0xff9a396f),
];
ThemeData style(bool dark, {int accent = 0}) {
  final tint = themeAccents[accent.clamp(0, themeAccents.length - 1)];
  final scheme =
      ColorScheme.fromSeed(
        seedColor: tint,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? Color.lerp(tint, Colors.white, .56) : tint,
        surface: dark ? const Color(0xff30203c) : Colors.white,
        onSurface: dark ? Colors.white : ink,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Nunito',
    fontFamilyFallback: const ['Roboto', 'HugShuffleEmoji'],
    scaffoldBackgroundColor: dark
        ? const Color(0xff1e1726)
        : const Color(0xfffff7fc),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      scrolledUnderElevation: 0,
    ),
    textTheme: Typography.material2021().black.apply(
      fontFamily: 'Nunito',
      fontFamilyFallback: const ['Roboto', 'HugShuffleEmoji'],
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 48),
        textStyle: font(15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(46, 46),
        textStyle: font(15, null, FontWeight.w800),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: font(15)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

TextStyle font(
  double size, [
  Color? color,
  FontWeight weight = FontWeight.w900,
]) => TextStyle(
  fontFamily: 'Nunito',
  fontFamilyFallback: const ['Roboto', 'HugShuffleEmoji'],
  fontSize: size,
  fontWeight: weight,
  height: 1.21,
  letterSpacing: size > 22 ? -.65 : 0,
  color: color,
);

Widget art(String name, double width) => SvgPicture.asset(
  'assets/$name.svg',
  width: width,
  excludeFromSemantics: true,
);
Widget pair(double width) => Image.asset(
  'assets/pair.png',
  width: width,
  fit: BoxFit.contain,
  excludeFromSemantics: true,
);

Widget panel(
  BuildContext context,
  List<Widget> items, {
  Color? color,
  double pad = 22,
}) => Container(
  width: double.infinity,
  padding: EdgeInsets.all(pad),
  decoration: BoxDecoration(
    color: color ?? Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(26),
    border: Border.all(color: const Color(0x143e1b41)),
  ),
  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: items),
);

Widget page(List<Widget> items, {double width = 1120}) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: BoxConstraints(maxWidth: width + 40),
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 42),
      children: items,
    ),
  ),
);

Widget line(String title, String link, VoidCallback fn) => Row(
  children: [
    Expanded(child: Text(title, style: font(24))),
    Flexible(
      child: TextButton(
        onPressed: fn,
        child: Row(
          children: [
            Flexible(child: Text(link)),
            const Icon(Icons.chevron_right_rounded, size: 20),
          ],
        ),
      ),
    ),
  ],
);

Future<void> open(BuildContext context, Widget screen) =>
    Navigator.push<void>(context, MaterialPageRoute(builder: (_) => screen));

Future<bool> confirm(
  BuildContext context,
  String title,
  String detail,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: font(22)),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
