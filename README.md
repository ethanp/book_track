# Books

## Why

**I want the books I start to get finished, or put down on purpose, instead of quietly forgotten.**

I read a few books at a time, on paper, on a screen and by ear, and finishing one can take months. At that speed it is hard to feel a book moving, and easy not to notice that one has stopped. Books makes the movement visible: where I am in each book, how fast I am really going, and when I will finish if I carry on like this.

Suppose I listened to 41% of *Piranesi* by September 10 and haven't touched it since. At the pace of those first days I would have finished in September. It is now October 31 and, counting the weeks I didn't listen, the app says February 10. Seeing that, I can pick it up tonight, accept February, or let it go. Any of those is fine. Not noticing is what the app is there to prevent.

## The idea

**A book in progress is a line heading for a finish date.** I do one thing, which is say where I am. The app works out the rest: percent, pace, finish date, and the history of what I read and when.

Goodreads can record progress, but doing it is cumbersome. Other reading apps tend to be about points or other people. This one is about me and the book I am in the middle of.

## How that guides design

- **Books in progress come first.** They are the only ones I can still do something about. Finished and abandoned books are the record.
- **Saying where I am takes seconds.** Everything else depends on it, so it has to be easy enough to do every time I put the book down. Use the page, time or percent in front of me, and ask for nothing the app can work out.
- **Pace is honest.** Days I didn't read count, so the finish date moves when I stop. It is a forecast, not a deadline.
- **A book is one book in any format.** Percent carries my place from the paperback to the audiobook.
- **Abandoning is a decision, not a failure.** The book keeps its place in my history.
- **No game and no audience.** The reward is the book.

When deciding what to add, emphasize or remove, ask **does this help me see where a book is heading, and choose what to do about it?**

## What it does

Books is a personal iPhone app with two tabs.

- **Library**: where is each book heading? Every book shows its percent, pace and start date, and the ones I am reading show a finish date, soonest first. Swipe a book right to log progress. Archived books move to their own page.
- **A book's page**: where is this book heading, and how did I get here? It opens on how far I am, when I started and my pace per day and per week, over a chart whose dotted line ends at the finish date. When I haven't logged for two weeks, the chart marks the quiet stretch and what the date was when I last read. Say where I am right below, and finish or abandon the book, or resume one I abandoned. Under that is a log of each day's reading. Tap the top bar for the author, formats and cover.
- **Stats**: what has my reading looked like over time? A calendar of reading days, pace, pages and hours, each book's line on one chart, and the split between formats.

Add a book by searching [Open Library](https://openlibrary.org), or enter it by hand.

### Screenshots

Made-up reading history, as of October 31, 2026.

| Library | A book's page |
| --- | --- |
| ![Library, with books in progress first](screenshots/homescreen.png) | ![Piranesi's progress and projected finish](screenshots/book-progress.png) |

Regenerate them with
`flutter test --update-goldens test/readme_screenshot_generator_test.dart`.

## Development notes

After updating Riverpod code, the generators should be run with eg. `dart run build_runner watch`.

Consider looking at the [Flutter Cookbook](https://docs.flutter.dev/cookbook) for ideas.

### Updating the app icon

Have a PNG of the icon 1024x1024px.

Overwrite the file at `assets/icon/app_icon.png` (as referenced by `flutter_launcher_icons` in
the `pubspec.yaml`).

Now execute

```shell
flutter pub get;
flutter pub run flutter_launcher_icons;
flutter clean;
```

### Updating app on the phone

This way we can run the app on the phone without tethering to the dev env.

* Start with a flutter build for ios in release mode (20sec)
  ```shell
  flutter build ios --release
  ```
* In XCode open the "blue on white" version of the xcode file
* Connect iPhone to laptop via physical wire
* Select iPhone (8) as output of XCode build
* Open menu-bar `Product > Archive` (20sec)
* It will open a dialog. Click "Distribute App", for "Release Testing" (10sec)
* Click "Export" to e.g. Desktop (5sec)
* Open "Apple Configurator" app on laptop
    * It will load iphone homescreen automatically (10sec)
* Open the directory that was exported to the Desktop
* Drag the `books.ipa` file onto the iphone homescreen (8sec)
* Then click replace (5sec)
* Wait for it to finish installing on the phone (5sec)
* Disconnect phone from laptop
