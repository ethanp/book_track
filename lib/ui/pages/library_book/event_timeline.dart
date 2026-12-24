import 'package:ethan_ui/ethan_ui.dart';
import 'package:books/data_model.dart';
import 'package:material_ui/material_ui.dart';

import 'progress_day_card.dart';

class const EventTimeline(final LibraryBook libraryBook)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      child: Column(
        children: [
          for (final (dayIndex, day)
              in libraryBook.progressEventDays.reversed.indexed) ...[
            if (dayIndex > 0) _stemJoiningDays(),
            ProgressDayCard(libraryBook, day),
          ],
        ],
      ),
    );
  }

  Widget _stemJoiningDays() {
    return Container(
      height: 16,
      width: 12,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [EColors.border, EColors.surfaceRaised, EColors.border],
        ),
      ),
    );
  }
}
