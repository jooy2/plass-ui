# Changelog

> This package's unreleased changes and its latest release. Every earlier release is in [`CHANGELOG.archive.md`](https://github.com/jooy2/plass-ui/blob/main/packages/flutter/CHANGELOG.archive.md), and [plass.cdget.com/changelog](https://plass.cdget.com/changelog) shows the whole history on one page. The React package keeps its own at [`packages/react/CHANGELOG.md`](https://github.com/jooy2/plass-ui/blob/main/packages/react/CHANGELOG.md), because the two version independently.

## vNext (2026--)

### Breaking changes

- **A chart stacked to full counts a negative value as no share.** It was drawn below the axis, over the category names, and its size was counted in the total, so the other shares came out too small. The readout and the chart's text keep its number. Use `PlBarStacking.stacked` or `PlAreaStacking.total` where the negative side has to be seen.
- **The `label` of a chart's value axis is read after the name of each series.** It is usually the unit, and a screen reader was given the numbers without it. The text of a chart that began "Revenue: Jan 12" now begins "Revenue (USD): Jan 12", so a test that compares it has to be updated. A chart stacked to full leaves it out, because its axis measures shares and its text does not.
- **A `PlNavigationMenu` with no `semanticLabel` needs one on a screen that also has a `PlAnchor`, a `PlBreadcrumb`, a `PlPagination` or a named bottom bar.** Those are navigation landmarks now, and in a debug build Flutter throws on a landmark with no name beside another one. Pass a name such as `semanticLabel: 'Main'`.
- **A `PlOtpField` waits for an input method to finish the last character before it calls `onCompleted`.** It was called at every key of a syllable composed in the last slot, while the next key could still change it, so 한글 typed into two slots completed as 한ㄱ, as 한그 and as 한글. It is now called once, when the composition ends, as the React field's `onComplete` is, and `onChanged` still hears every key. On Android the code is completed as it is composed, as in the React field, because some Android keyboards leave everything they type composing.

### Added

- **`PlSelect.multiple` holds a set of values.** A set had to be built from a `PlCombobox` or a group of checkboxes. It takes `value` as a `List<T>` and calls `onChanged` with the whole new list, in the order the values were chosen. A press on a row adds it or takes it off, Enter and Space do the same on the highlighted row, and the list stays open. The trigger writes the chosen labels joined by commas and cuts them with an ellipsis rather than growing wider, and a screen reader hears them as its value.
- **`PlSelect` takes `indicator`, typed `PlSelectIndicator`.** A row could only say it was chosen with a tick. `PlSelectIndicator.checkbox`, the default on `PlSelect.multiple`, draws the library's checkbox in every row, and `PlSelectIndicator.radio` draws its radio on a single select. An assertion refuses a checkbox on a single select and a radio on `PlSelect.multiple`.
- **`PlSelect` takes `closeOnSelect`.** It is `true` for a single select and `false` on `PlSelect.multiple`, so a set stays open while it is filled in, and either can be turned the other way. Escape, a press outside, the system back, a press on the trigger and the focus leaving still close the list.
- **`PlSelect` takes `open` and `onOpenChanged`, as `PlDatePicker` and `PlTreeSelect` do.** A caller could not tell when the list opened or closed, or open it from outside. Left out, the select holds its own. A press that `closeOnSelect` keeps from closing the list is not reported as a close, a select that cannot be used stays shut whatever `open` says, and a list opened from outside lands on the chosen row with the focus on the trigger, as a pressed one does.
- **`PlCombobox.multiple` takes the set as `value`, the name the single form and `PlSelect.multiple` use.** `values` still works and is deprecated; it goes in 2.0.0.

### Fixed

- **A `PlSelect` made read-only while its list is open closes the list.** Turning on `readOnly` left the list up, and a row pressed in it still changed the value. The list now closes, stays closed when the lock lifts, and `onOpenChanged` hears that it went, as it does when `disabled` closes it.
- **A `PlCarousel` goes back to its slide when the parent turns a swipe down.** A parent that did not take the slide `onChanged` reported left the strip on it, under the dot of another one. The strip now returns once the finger is up and the swipe is over.
- **A `PlCarousel` with no `onChanged` cannot be swiped.** It is documented as frozen, and a swipe still moved it. A new `value` still does.
- **A disabled `PlToggleGroup` turns off every member.** A `PlToggle` with `disabled: false` in one still changed the set. A toggle in a `PlButtonGroup` can still opt out.
- **`PlRating` offers no score past its last star.** With a `precision` that does not divide a star evenly, the scores ran into the next star: `0.4` offered 5.2 out of 5, and `0.3` never reached a whole star. Every star is now cut into equal parts, so both give thirds.
- **`PlRating` reads a `value` that is not a number as no rating.** An average over no reviews is `0 / 0`, and it drew five full stars.
- **`PlStat` reads a `change` that is not a finite number as no change.** Growth from a previous period of nothing is a division by zero, and it was written as "NaN%" or "+Infinity%" with an arrow. A `changeLabel` is still written, without one.
- **`PlAnimateCounter` no longer throws for a `value` that is not a finite number.** It is written at once, with no count to it or from it.
- **`PlGaugeChart` reads a `value` that is not a number as `null`.** It wrote "NaN" in the middle of the dial and in its name.
- **`PlGaugeChart` says there is nothing to draw when `max` is below `min`.** It filled the arc by a share of a range that runs backwards. `PlMeter` leaves its bar at nothing there, and the two are meant to read the same.
- **`PlMeter` hands `formatValue` the value it draws.** A value past the end of the range was drawn at the end and written as it came, so a full bar could read "140 of 100". `formatValue` now gets the value held inside the range, as on the progress indicators.
- **A `PlSlider` with several thumbs draws values past the end of its range.** A saved price filter whose `max` had since come down threw in the build. The thumbs sit at the end until they are moved.
- **A `PlTour` opened again after Done starts from the beginning.** It opened on its last step, with nothing left but Done. One that was skipped still goes on from where it was left, and a `step` of the caller's own is left alone.
- **A `PlTour` lights its target where it is drawn.** Inside something scaled, or in a navigator that does not start at the corner of the screen, the light and the card were in the wrong place.
- **A `PlHoverCard` disabled during its wait stays closed.** The wait ran on, so a card that had just been switched off opened.
- **A `PlScrollZone` in `hold` mode answers a second press.** Every press after the first threw in a debug build, and the strip stood still.
- **Two quick taps on a `hold` button of a `PlScrollZone` are two taps.** The wait of the first ended during the second, which was then taken for a hold and left the strip between two cards.
- **A text field inside a `PlScrollArea`, a `PlScrollZone`, a `PlTable` or a `PlDataTable` keeps the keys of its caret.** The box took the arrows, Home, End and the page keys first, so the box scrolled and the caret stayed where it was.
- **The body of a `PlModal` scrolls from the keyboard.** A long text with nothing to focus in it could not be read past the edge without a pointer. The body is a focus stop while it is taller than its room.
- **The body of a `PlDrawer` scrolls from the keyboard.** A long text with nothing to focus in it could not be read past the edge without a pointer. The body is a focus stop while it is taller than its room.
- **`PlCodeBlock` scrolls from the keyboard.** Code past the edge was out of reach without a pointer. The code is a focus stop while there is more of it than fits, and the arrows, Page Up, Page Down, Home and End scroll it.
- **`PlCodeBlock` keeps code left to right in a right-to-left app.** The lines lined up on the right, and the punctuation that ends a line was drawn at its start. The bar above the code still follows the app.
- **`PlCodeBlock` says "Copied" for the whole wait after a second copy.** The wait of the first copy ended it early.
- **`PlColorPicker` shows a colour that comes back after it was cleared.** The value field stayed empty when the same colour was set again.
- **A `PlColorPicker` whose `value` goes back to `null` starts over on its own blue.** It kept the last colour.
- **The × of a `PlColorPicker` takes its word from the label pack.** It said "Clear" in every language. `PlColorPickerLabels.clear` still replaces it.
- **A popup opens above its field when a soft keyboard leaves no room under it.** The list of a `PlCombobox` in the lower half of a phone opened behind the keyboard its own field had brought up. Every popup now counts the keyboard as the edge of the screen: a select, the pickers, a menu, a popover, a tooltip and a hover card.
- **A `PlCommandPalette` stands above a soft keyboard.** Its field takes the focus as it opens, so on a phone the keyboard came up over the list. The list now ends where the keyboard starts and scrolls in what is left.
- **`PlAnchor`, `PlBreadcrumb`, `PlPagination`, `PlBottomNavigation` and `PlFloatingBottomNavigation` are navigation landmarks.** They were named groups, which a screen reader's list of landmarks leaves out. `PlNavigationMenu` was one already, and the React build draws a `<nav>` for all of them. A bottom bar is one once its `label` names it.
- **The viewer of a `PlGallery` keeps its place while a picture loads.** With no size yet, the picture took none, and the two arrows met in the middle. It holds a frame in the shape of the item's `ratio`, or a square one.
- **The viewer of a `PlGallery` follows a set that gets shorter.** It threw a `RangeError` when the open picture was taken out of `items`. It goes to the last picture left, and closes when there is none.
- **A `PlGallery` caption over a pale picture can be read.** The wash faded out from the bottom of the caption up, so there was little of it behind the title. It is one darkness behind the words and fades out above them.
- **A `PlGallery` tile with an empty `semanticLabel` is named by its place alone.** Its name started with a dash.
- **A step through the viewer of a `PlGallery` no longer builds every tile behind it.**
- **The header box of a `PlDataTable` counts only the rows it can tick.** With a ticked row held by `isRowSelectable`, it could show every row as ticked while one stood empty, or never show it at all.
- **The tick column of a single-selection `PlDataTable` has a name.** Its heading was empty to a screen reader. It reads `selectRowLabel`.
- **A `PlDataTable` with many ticked rows builds faster.** Every row was looked up in the whole list of ticked keys.
- **`PlTimePicker` and `PlDateTimePicker` never hand back a time outside the bounds.** With a minimum of 09:30, choosing the 9 gave 09:00. The minutes move to the nearest row that can be chosen, and so does every column under the one that was pressed, for a `shouldDisableTime` as well.
- **An hour chosen first in an empty `PlTimePicker` is on the hour.** It took the minutes and the seconds of the moment the picker was mounted.
- **Now follows the steps in `PlTimePicker` and `PlDateTimePicker`.** At 09:44 with a `minuteStep` of 15 it gives 09:30, where it gave a time no row stands for. It cannot be pressed when `shouldDisableTime` blocks its hour or its minute.
- **A step of `0` on a clock is read as `1`.** It could not be laid out.
- **A preset of a `PlDateRangePicker` respects its bounds.** One that starts or ends outside `minDate` and `maxDate`, or on a day `shouldDisableDate` blocks, cannot be pressed. It used to be taken as it was.
- **`PlCalendar` moves to the month of a value set from outside.** The value changed and the month on screen did not, so the chosen day was out of sight. A calendar whose `month` is controlled stays where it is told.
- **`PlFile.readableSize` writes a size just under a unit in the next one.** 999,600 bytes were `1000 kB` and are `1.0 MB`, and 9,960,000 were `10.0 MB` and are `10 MB`.
- **The link card of a `solid` `PlChatBubble` can be read.** Its site and its description were drawn at 70% and 80% of the ink, over a wash of the same ink, which came to as little as 2.6:1 on the fill. The words take all of the ink now, and the line round the card marks it in place of the wash.
- **`PlHeatmapChart` colours +x and −x on mirrored steps of its diverging scale.** A value exactly between two steps went up on both sides, so +1 was tinted and −1 was left on the neutral.
- **A `PlPieChart` of one slice is a whole circle.** The gap that parts two slices was cut into it, with nothing on the other side.
- **A chart axis whose `min` is above its `max` is drawn the right way round.** It threw. An axis with one end pinned past all of the data opens from that end, where it threw as well, and an end that is not a number is ignored. The `min` and `max` of a `PlSparkline`, a `PlHeatmapChart` and a `PlTimelineChart` are read the same way.
- **A log axis starts on the power of ten it should.** A lowest value of 1,000 started the axis at 100, and a highest one of 0.001 could end it a decade late.
- **A chart's `reference` line is always on the plot.** A target above every value was drawn over whatever stood above the chart. The axis is stretched to hold it now, on a `PlTimelineChart` as well, and a line past an end you pinned is left out. Pin the `max` of `yAxis` to keep the axis where it was.
- **A bar stops on an axis pinned short of it.** It ran on past the edge of the plot, by up to the radius of a marker. A `PlScatterChart` point off the plot is not a mark the pointer or the arrow keys can reach.
- **The ticks of a chart axis are never rounded into each other.** An axis from 0 to 0.005 was labelled 0 at nearly every tick, and one from 10,000 to 10,010 was labelled `10K` at all of them. A value under 0.01 keeps its first two digits in the readout as well, where it was written as 0, and a chart stacked to full writes a tick at 2.5% as `2.5%` and not as `2%`.
- **A `PlOtpField` given another `controller` reports nothing until the code changes.** The code the new one came with was compared with the last code of the old one, so moving the caret called `onChanged`, and `onCompleted` where every slot was filled, for a code nobody had typed.

## 1.10.1 (2026-11-26)

### Fixed

- **A Flutter preview on the documentation site stops growing when a field in it is pressed.** The preview took the handles a field puts up for its caret and its selection for a popup, and asked the page for a taller frame on every frame, until the field was squeezed out of sight. Only a press outside the preview brought it back.
