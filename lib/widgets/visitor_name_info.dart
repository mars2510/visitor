import 'package:flutter/material.dart';
import '../models/visitor_model.dart';
import '../utils/constants.dart';

Widget buildVisitorNameInfo(VisitorModel visitor) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      buildInfoRow('Nama', visitor.displayName, isBold: true),
      if (visitor.additionalVisitorNames.isNotEmpty)
        buildInfoRow('Nama lainnya', visitor.additionalVisitorNames.join('\n')),
    ],
  );
}
