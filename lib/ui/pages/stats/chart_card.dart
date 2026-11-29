import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';

class const ChartCard({
  required final String title,
  required final Widget chart,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ECard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(
                top: ELayout.spaceLg,
                bottom: ELayout.spaceXl,
                left: ELayout.spaceLg,
              ),
              child: Text(title, style: EText.sectionTitle),
            ),
          ),
          SizedBox(
            height: 300,
            child: Padding(
              padding: const EdgeInsets.only(
                left: 18,
                right: 35,
                top: ELayout.spaceSm,
                bottom: 14,
              ),
              child: chart,
            ),
          ),
        ],
      ),
    );
  }
}
