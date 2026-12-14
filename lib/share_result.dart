import 'package:flutter/material.dart';
import 'recap_card.dart';

/// Only pass a short public label and a summary here. Free-form answers,
/// private names and other personal details don't belong in result cards.
class ResultCard extends StatelessWidget {
  const ResultCard({super.key, required this.title, required this.detail});
  final String title, detail;
  @override
  Widget build(BuildContext context) =>
      RecapCard.result(title: title, detail: detail);
}
