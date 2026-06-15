import 'package:flutter/material.dart';

extension SizeExtension on num {
  double h(BuildContext context) => MediaQuery.of(context).size.height * (this / 100);

  double w(BuildContext context) => MediaQuery.of(context).size.width * (this / 100);

  double sp(BuildContext context) => MediaQuery.of(context).size.width * (this / 1000);
}
