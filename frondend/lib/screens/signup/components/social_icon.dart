import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:frondend/constants.dart';

class SocalIcon extends StatelessWidget {
  const SocalIcon({
    super.key,
    required this.iconSrc,
    required this.press,
    required this.iconColor,
  });

  final String iconSrc;
  final Color iconColor;
  final void Function() press;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: press,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(
            width: 2,
            color: cPrimaryColor,
          ),
          shape: BoxShape.circle,
          color: cPrimaryLightColor,
        ),
        child: SvgPicture.asset(
          iconSrc,
          height: 20,
          width: 20,
          colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
        ),
      ),
    );
  }
}
