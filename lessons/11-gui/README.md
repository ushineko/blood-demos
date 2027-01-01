# 11: A desktop program

A window in the style of the ushineko tools, drawn by Blood's `ui` package. The reusable part is the package
[`desygn`](../../desygn), which applies the rules of [fynedesygn](https://github.com/ushineko/fynedesygn). The program in
this lesson is a gallery of it.

```text
blood run lessons/11-gui
```

`--scheme "Breeze Light"` and `--section Shell` choose how it opens. With `--headless-render FILE.png --frames 2` it draws
to a file and opens no window.

![The fynedesygn gallery on the left and this one on the right, in Breeze Dark](side-by-side.png)

```mermaid
flowchart LR
    go["fynedesygn: Go source"] -->|"schemes.sh"| schemes["desygn: nine colour schemes"]
    schemes --> widgets["desygn: widgets and window"]
    widgets --> gallery["gallery: draw"]
    state["gallery: State"] --> gallery
    gallery -->|"a click sends a Msg"| on["gallery: on"]
    on -->|"changes"| state
```

The tests need no window and no graphics card. `ui.Scene` lays out the program, takes clicks and keys, and runs its timers
on a clock that the test moves.

```console
$ blood test lessons/11-gui
ok listed=0 picked=12 executed=12 passed=12 failed=0 skipped=0 refused=0
```

`check.sh` then draws all nine schemes and compares exact colours with the Go source. It also uses the program in a real
Wayland compositor that opens nothing on the desktop.

```text
$ lessons/11-gui/check.sh
live: hover, navigation, Ctrl+R and the scheme switch work in one run of the program
offscreen: 9 schemes drawn with their exact window, button and selection colours
```

## What to look for

- **State, `draw` and `on`.** `draw` describes the whole window from the state. `on` is the only place that changes the
  state. A scheme switch is one number, and there is no widget to update.
- **Nothing temporary moves the interface.** The banner and the busy popup are layers above the page. A test compares the
  position of every widget in every section, with and without them.
- **One scroller for each section.** The window owns it. A test counts them.
- **A late timer is harmless.** Each job and each banner has a number, and a timer for an older one does nothing.
- **A size worked out in `draw` can be old.** `ui` lays the window out again after a resize without calling `draw`. The
  navigation is therefore a track with a share of the width. The first version of `desygn` computed the width, and a
  small window showed the error.
- **The palettes are generated.** `desygn/schemes.sh` reads the Go source at a fixed commit and fails when a value differs.
  `--update` writes the file again.

## Differences from the fynedesygn gallery

Compared side by side in Breeze Dark at 1180 x 760, with fynedesygn `adf31c2`. The colours are equal. The lines, texts and
buttons that both have are within 2 points of each other in the first rows.

| Difference | Reason |
|---|---|
| No icons in the navigation and on buttons | Fyne's icons are not part of `ui`. The spec allows text only |
| No scrollbar and no shadow at the end of the page | `ui` 0.0.30 draws no scrollbar. The mouse wheel works |
| Text rows are 33 points high and not 32.4 | `ui` rounds the height of a line. The rows drift apart by half a point each |
| The signs for a status have its colour, and a failure is a cross | They are drawn as lines. Fyne uses its icons in the text colour |
| A value without a status starts 6 points further left | All values of a card line up |
| A text field shows its focus with the caret only, and the caret of an empty one has the colour of the hint | `ui` draws the hint and the caret in the colour of the text, and the border does not follow the focus |
| The navigation cannot be made wider with the mouse, and has no groups | Not built |
| The scheme is chosen with buttons and not from a list | `desygn` has no list to choose from |
| No tables, forms, tooltips, dialogs, fonts, wizards or glance windows | Outside the scope of the spec |

## Limits

- Tested on Linux with Wayland. X11, macOS and Windows are untested.
- Screen readers are untested.
- The chosen scheme is not saved.
- `ui` is native code that runs with the user's privileges, so `package.blood` allows it by name.
