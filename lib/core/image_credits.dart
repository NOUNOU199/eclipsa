import 'package:flutter/material.dart';

const astronomyImageCredits = <String, String>{
  'carina.jpg': 'NASA, ESA, CSA, and STScI',
  'andromeda.jpg':
      'NASA, ESA, J. Dalcanton, B. F. Williams, and L. C. Johnson (University of Washington), the PHAT team, and R. Gendler',
  'orion.jpg':
      'NASA, ESA, M. Robberto (Space Telescope Science Institute/ESA), and the Hubble Space Telescope Orion Treasury Project Team',
  'jupiter.jpg': 'NASA/JPL/University of Arizona',
};

class ImageCredit extends StatelessWidget {
  const ImageCredit(this.image, {super.key});
  final String image;

  @override
  Widget build(BuildContext context) {
    final credit = astronomyImageCredits[image];
    if (credit == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        'Image · $credit',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 10,
        ),
      ),
    );
  }
}
