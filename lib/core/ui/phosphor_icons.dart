// GENERATED from phosphor_flutter 2.1.0 (MIT, phosphoricons.com): only the
// icons this app uses. The package's own Dart classes extend IconData, which
// Flutter 3.50 no longer allows, so we keep its fonts and declare plain
// IconData constants here. Regenerate after adding an icon.
// ignore_for_file: constant_identifier_names
import 'package:flutter/widgets.dart';

const _pkg = 'phosphor_flutter';

/// Renders a Phosphor icon. Duotone icons get their faded second layer.
class PhosphorIcon extends StatelessWidget {
  final IconData? icon;
  final double? size;
  final Color? color;
  final double duotoneSecondaryOpacity;
  final Color? duotoneSecondaryColor;
  final String? semanticLabel;

  const PhosphorIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.duotoneSecondaryOpacity = 0.25,
    this.duotoneSecondaryColor,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    if (icon == null) return SizedBox.square(dimension: size ?? 24);
    final main = Icon(
      icon,
      size: size,
      color: color,
      semanticLabel: semanticLabel,
    );
    final second = icon.fontFamily == 'PhosphorDuotone'
        ? _duotoneSecondary[icon.codePoint]
        : null;
    if (second == null) return main;
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: duotoneSecondaryOpacity,
          child: Icon(
            second,
            size: size,
            color: duotoneSecondaryColor ?? color,
          ),
        ),
        main,
      ],
    );
  }
}

abstract final class PhosphorIconsDuotone {
  static const arrowCircleDown = IconData(
    0xe029,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const arrowCircleUp = IconData(
    0xe031,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const arrowsSplit = IconData(
    0xed3d,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const bank = IconData(
    0xe0b5,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const bell = IconData(
    0xe0cf,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const bellRinging = IconData(
    0xe5e9,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const bookOpenText = IconData(
    0xe8f3,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const bookmarkSimple = IconData(
    0xe0eb,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const books = IconData(
    0xe759,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const brain = IconData(
    0xe74f,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const briefcase = IconData(
    0xe0ef,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const broom = IconData(
    0xec55,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const buildings = IconData(
    0xe105,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const calendarCheck = IconData(
    0xe713,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const calendarX = IconData(
    0xe10d,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const camera = IconData(
    0xe10f,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const car = IconData(
    0xe113,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const chartBar = IconData(
    0xe151,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const chartLine = IconData(
    0xe155,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const chartLineUp = IconData(
    0xe157,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const chartPie = IconData(
    0xe159,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const checkCircle = IconData(
    0xe185,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const clock = IconData(
    0xe19b,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const clockCountdown = IconData(
    0xed2d,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const clockCounterClockwise = IconData(
    0xe1a1,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const cloudSlash = IconData(
    0xe1b7,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const coins = IconData(
    0xe78f,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const cpu = IconData(
    0xe611,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const crane = IconData(
    0xed4b,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const cube = IconData(
    0xe1db,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const currencyInr = IconData(
    0xe559,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const deviceMobile = IconData(
    0xe1e1,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const drop = IconData(
    0xe211,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const export = IconData(
    0xeaf1,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const eye = IconData(
    0xe221,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const filmSlate = IconData(
    0xe8c3,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const fire = IconData(
    0xe243,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const flag = IconData(
    0xe245,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const flame = IconData(
    0xe625,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const funnel = IconData(
    0xe267,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const funnelX = IconData(
    0xe26d,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const gauge = IconData(
    0xe629,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const gavel = IconData(
    0xea33,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const globe = IconData(
    0xe289,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const globeHemisphereEast = IconData(
    0xe28b,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const graduationCap = IconData(
    0xe62d,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const handCoins = IconData(
    0xea8d,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const hourglass = IconData(
    0xe2b3,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const imageSquare = IconData(
    0xe2cd,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const images = IconData(
    0xe837,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const key = IconData(
    0xe2d7,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const leaf = IconData(
    0xe2db,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const lightbulb = IconData(
    0xe2dd,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const lightning = IconData(
    0xe2df,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const linkBreak = IconData(
    0xe2e5,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const lock = IconData(
    0xe2fb,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const lockKey = IconData(
    0xe2ff,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const magnifyingGlassMinus = IconData(
    0xe30f,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const medal = IconData(
    0xe321,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const monitor = IconData(
    0xe32f,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const moon = IconData(
    0xe331,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const newspaper = IconData(
    0xe345,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const path = IconData(
    0xe39d,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const piggyBank = IconData(
    0xea05,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const pill = IconData(
    0xe701,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const presentationChart = IconData(
    0xe657,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const pulse = IconData(
    0xe001,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const puzzlePiece = IconData(
    0xe597,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const question = IconData(
    0xe3eb,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const rocket = IconData(
    0xe3ff,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const rocketLaunch = IconData(
    0xe401,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const scales = IconData(
    0xe751,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const scan = IconData(
    0xebb7,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const sealCheck = IconData(
    0xe607,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const shieldCheck = IconData(
    0xe40f,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const shoppingCart = IconData(
    0xe41f,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const signOut = IconData(
    0xe42b,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const slidersHorizontal = IconData(
    0xe435,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const sparkle = IconData(
    0xe6a3,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const squaresFour = IconData(
    0xe465,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const star = IconData(
    0xe46b,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const sun = IconData(
    0xe473,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const textAa = IconData(
    0xe6ef,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const trash = IconData(
    0xe4a7,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const trendDown = IconData(
    0xe4ad,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const trendUp = IconData(
    0xe4af,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const trophy = IconData(
    0xe67f,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const wallet = IconData(
    0xe68b,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const warning = IconData(
    0xe4e1,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const waveform = IconData(
    0xe803,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const wifiSlash = IconData(
    0xe4f3,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
  static const xCircle = IconData(
    0xe4f9,
    fontFamily: 'PhosphorDuotone',
    fontPackage: _pkg,
  );
}

abstract final class PhosphorIconsBold {
  static const arrowCounterClockwise = IconData(
    0xe038,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowDown = IconData(
    0xe03e,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowDownRight = IconData(
    0xe042,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowLeft = IconData(
    0xe058,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowRight = IconData(
    0xe06c,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowSquareOut = IconData(
    0xe5de,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowUp = IconData(
    0xe08e,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowUpRight = IconData(
    0xe092,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowsClockwise = IconData(
    0xe094,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const arrowsLeftRight = IconData(
    0xe0a0,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const caretRight = IconData(
    0xe13a,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const check = IconData(
    0xe182,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const dotsSixVertical = IconData(
    0xeae2,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const dotsThreeVertical = IconData(
    0xe208,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const magnifyingGlass = IconData(
    0xe30c,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const minus = IconData(
    0xe32a,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const plus = IconData(
    0xe3d4,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const shuffle = IconData(
    0xe422,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const sortAscending = IconData(
    0xe444,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const trendDown = IconData(
    0xe4ac,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const trendUp = IconData(
    0xe4ae,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
  static const x = IconData(
    0xe4f6,
    fontFamily: 'PhosphorBold',
    fontPackage: _pkg,
  );
}

abstract final class PhosphorIconsFill {
  static const bookmarkSimple = IconData(
    0xe0ea,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const fastForward = IconData(
    0xe6a6,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const fire = IconData(
    0xe242,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const graduationCap = IconData(
    0xe62c,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const house = IconData(
    0xe2c2,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const lightning = IconData(
    0xe2de,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const medalMilitary = IconData(
    0xecfc,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const paperPlaneRight = IconData(
    0xe396,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const pause = IconData(
    0xe39e,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const play = IconData(
    0xe3d0,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const playCircle = IconData(
    0xe3d2,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const skipForward = IconData(
    0xe5a6,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const star = IconData(
    0xe46a,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
  static const wallet = IconData(
    0xe68a,
    fontFamily: 'PhosphorFill',
    fontPackage: _pkg,
  );
}

abstract final class PhosphorIconsRegular {
  static const bellRinging = IconData(
    0xe5e8,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const bookOpenText = IconData(
    0xe8f2,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const bookmarkSimple = IconData(
    0xe0ea,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const bug = IconData(
    0xe5f4,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const circle = IconData(
    0xe18a,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const fileText = IconData(
    0xe23a,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const gear = IconData(
    0xe270,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const graduationCap = IconData(
    0xe62c,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const house = IconData(
    0xe2c2,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const info = IconData(
    0xe2ce,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const listChecks = IconData(
    0xeadc,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const lockKey = IconData(
    0xe2fe,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const minusCircle = IconData(
    0xe32c,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const question = IconData(
    0xe3e8,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const receipt = IconData(
    0xe3ec,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const shieldCheck = IconData(
    0xe40c,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const trash = IconData(
    0xe4a6,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
  static const wallet = IconData(
    0xe68a,
    fontFamily: 'PhosphorRegular',
    fontPackage: _pkg,
  );
}

const _duotoneSecondary = <int, IconData>{
  0xe029: IconData(0xe028, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe031: IconData(0xe030, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xed3d: IconData(0xed3c, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe0b5: IconData(0xe0b4, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe0cf: IconData(0xe0ce, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe5e9: IconData(0xe5e8, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe8f3: IconData(0xe8f2, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe0eb: IconData(0xe0ea, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe759: IconData(0xe758, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe74f: IconData(0xe74e, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe0ef: IconData(0xe0ee, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xec55: IconData(0xec54, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe105: IconData(0xe102, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe713: IconData(0xe712, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe10d: IconData(0xe10c, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe10f: IconData(0xe10e, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe113: IconData(0xe112, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe151: IconData(0xe150, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe155: IconData(0xe154, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe157: IconData(0xe156, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe159: IconData(0xe158, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe185: IconData(0xe184, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe19b: IconData(0xe19a, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xed2d: IconData(0xed2c, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe1a1: IconData(0xe1a0, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe1b7: IconData(0xe1b6, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe78f: IconData(0xe78e, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe611: IconData(0xe610, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xed4b: IconData(0xed48, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe1db: IconData(0xe1da, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe559: IconData(0xe558, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe1e1: IconData(0xe1e0, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe211: IconData(0xe210, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xeaf1: IconData(0xeaf0, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe221: IconData(0xe220, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe8c3: IconData(0xe8c2, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe243: IconData(0xe242, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe245: IconData(0xe244, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe625: IconData(0xe624, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe267: IconData(0xe266, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe26d: IconData(0xe26c, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe629: IconData(0xe628, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xea33: IconData(0xea32, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe289: IconData(0xe288, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe28b: IconData(0xe28a, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe62d: IconData(0xe62c, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xea8d: IconData(0xea8c, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2b3: IconData(0xe2b2, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2cd: IconData(0xe2cc, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe837: IconData(0xe836, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2d7: IconData(0xe2d6, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2db: IconData(0xe2da, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2dd: IconData(0xe2dc, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2df: IconData(0xe2de, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2e5: IconData(0xe2e4, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2fb: IconData(0xe2fa, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe2ff: IconData(0xe2fe, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe30f: IconData(0xe30e, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe321: IconData(0xe320, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe32f: IconData(0xe32e, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe331: IconData(0xe330, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe345: IconData(0xe344, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe39d: IconData(0xe39c, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xea05: IconData(0xea04, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe701: IconData(0xe700, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe657: IconData(0xe656, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe001: IconData(0xe000, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe597: IconData(0xe596, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe3eb: IconData(0xe3e8, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe3ff: IconData(0xe3fc, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe401: IconData(0xe3fe, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe751: IconData(0xe750, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xebb7: IconData(0xebb6, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe607: IconData(0xe606, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe40f: IconData(0xe40c, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe41f: IconData(0xe41e, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe42b: IconData(0xe42a, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe435: IconData(0xe434, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe6a3: IconData(0xe6a2, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe465: IconData(0xe464, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe46b: IconData(0xe46a, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe473: IconData(0xe472, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe6ef: IconData(0xe6ee, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe4a7: IconData(0xe4a6, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe4ad: IconData(0xe4ac, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe4af: IconData(0xe4ae, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe67f: IconData(0xe67e, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe68b: IconData(0xe68a, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe4e1: IconData(0xe4e0, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe803: IconData(0xe802, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe4f3: IconData(0xe4f2, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
  0xe4f9: IconData(0xe4f8, fontFamily: 'PhosphorDuotone', fontPackage: _pkg),
};
