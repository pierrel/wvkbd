# wvkbd - On-screen keyboard for wlroots that sucks less

<img src="https://raw.githubusercontent.com/jjsullivan5196/wvkbd/master/contrib/wvkbd-mobintl.jpg" width=300 /> <img src="https://raw.githubusercontent.com/jjsullivan5196/wvkbd/master/contrib/wvkbd-mobintl-cyrillic.jpg" width=300 />

This project aims to deliver a minimal but practically usable implementation of a wlroots on-screen
keyboard in legible C. This will **only** be a keyboard, not a feedback buzzer,
led blinker, or anything that requires more than what's needed to input text
quickly. The end product should be a static codebase that can be patched to add
new features.

## Features

 - Typing, modifier locking, layout switching
 - Positive visual feedback on key presses
 - Custom layouts and underlying keymaps
 - On-the-fly layout and keymap switching
 - Custom color schemes
 - Proper font drawing
 - Intuitive layouts
 - International layouts (cyrillic, arabic, persian, greek, georgian)
 - Support for 'Copy' keys which are not on the keymap
 - Emoji support
 - Compose key for character variants (e.g. diacritics)
 - Show/hide keyboard on signals (SIGUSR1 = hide, SIGUSR2 = show, SIGRTMIN = toggle)
 - Automatic portrait/landscape detection and subsequent layout switching


<img src="https://raw.githubusercontent.com/jjsullivan5196/wvkbd/master/contrib/wvkbd-mobintl-landscape.jpg" width=640 />

There are some areas that still need work:

 - Make sure the virtual input method in wayland is working as best as it can
 - Support for input method protocol in wayland, ability to respond to text
   fields

## Install

You'll need the following developer packages

 - cairo
 - pango
 - wayland-client
 - xkbcommon

You also need [scdoc](https://git.sr.ht/~sircmpwn/scdoc/) to generate the documentation.

Make any customizations you would like in `config.def.h` and run `make`

The default set of layouts is called `mobintl` *(mobile international)*, which groups various layouts aimed at mobile devices
and also attempts to accommodate various international users. The resulting binary is called `wvkbd-mobintl`.

You can, however, define your own layouts by copying and modifying `layout.mobintl.h` and `keymap.mobintl.h`
(replace `mobintl` for something like `yourlayout`). Then make your layout set using `make LAYOUT=yourlayout`, and
the resulting binary will be `wvkbd-yourlayout`

## Usage

Run `wvkbd-mobintl` (or the binary for your custom layout set).

You can switch between the layouts/layers of the keyboard by pressing the
⌨ key (little keyboard) the bottom-left (press shift to iterate back instead of
forward). If you only want a subset of the available layers, you can define
which you want and in what order you want to cycle through them using the
`-l` parameter (or `--landscape-layers` for landscape mode). This takes takes a ordered comma separated list of layout names
that are defined in your layout set.

The keyboard has a grab handle along its top edge. Drag the handle down to
collapse the keyboard. The handle then stays at the bottom of the screen;
tap it or drag it upward to restore the keys. Gestures must start on the handle,
not a key. Expanded taps and short or sideways drags do not collapse the keys.
A vertical drag needs 15 logical pixels and activates on release; cancellation
or sliding off the handle horizontally cancels it. The full-width band reserves
30 logical pixels, keeping the application's echo area clear in both states.
The expanded handle sits above the unchanged key grid. This absolute placement
assumes the phone output has no other bottom panel.

The existing process controls are unchanged: `SIGUSR1` fully hides the keyboard
and its handle, `SIGUSR2` shows the expanded keyboard, and `SIGRTMIN` toggles full
visibility; from the collapsed state it fully hides the handle. `--hidden` starts
with neither surface visible. These controls save
some start up time and may be appropriate in low-resource environments.

Wvkbd has an output mode `-o` that will echo its output to standard output. This facility can be used if users want
audio/haptic feedback, a feature explicitly out of scope for wvkbd. To achieve this, simply pipe wvkbd's output through the external tool
[clickclack](https://git.sr.ht/~proycon/clickclack):

`$ wvkbd-mobintl -l simple,special,emoji -o | clickclack -V -f keypress.wav`

Another output mode, `-O` will let the keyboard output keys which are swiped over. It can be used by an external program, such as [swipeGuess](https://git.sr.ht/~earboxer/swipeGuess) to get swipe-typing support.

`$ wvkbd-mobintl -O | swipeGuess.sh words.txt | completelyTypeWord.sh`

### Modifier swipes

`--mod-swipe` makes ordinary character keys emit on release: release in place
types the character once, a short upward swipe emits Ctrl plus the character,
short downward emits Alt plus it, and short predominantly rightward emits Ctrl
and Alt together (Emacs C-M-) plus it. On a primary Latin layout, a continuing
horizontal or diagonal path can instead insert the best of up to three ranked
local dictionary matches. A rightward modifier candidate can become a glide only
after the same two-letter, travel, horizontal-span, and trace requirements. It
compares the motion path to the current key geometry, so crossing neighboring
keys while tracing a word is normal. Before glide takeover, a rightward modifier
candidate shows `C-M-` in the popup. During glide tracing the popup is empty and
the crossed keys are highlighted. After insertion, the ranked matches cover the
keyboard's top row. Tap one to replace the emitted word and trailing Space in one
keyboard-owned transaction. A press highlights its candidate; releasing outside
that cell cancels selection, while returning before release restores it. Tapping
an unused candidate cell dismisses the strip. The separate popup remains
input-empty. Space remains a tap. Punctuation does not glide, but retains its tap
and short Ctrl/Alt/Ctrl+Alt modifier-swipe behavior. An unrecognized qualified
glide inserts nothing. Without a working private learning sink it shows `?` in
the popup; with a working sink supplied via `--glide-learning-fd 3` it instead
shows `Misswipe` and `Missing` choices for explicit local attribution. The next
ordinary input clears either surface. The gesture-takeover threshold is the
floor of 40% of the key height,
with a 12-pixel minimum. Upward and downward gestures require at least twice as
much vertical as horizontal movement; Ctrl+Alt requires positive horizontal
movement at least twice the absolute vertical movement. Each recognized word
emits one
trailing Space. Before another accepted keyboard input, a plain Backspace
retracts that word and its Space. An explicit Space is coalesced with the emitted
separator, while ordinary punctuation replaces it, so both produce normal text.
Tapping Shift or CapsLock preserves the pending separator decision for the
following key.
External focus, cursor, and hardware edits are not observable.

With an armed private learning sink, selecting the second or third candidate
demotes the emitted word for that glide immediately. A plain Backspace that
retracts the whole just-emitted word and its trailing Space does the same,
including after selecting an alternate. The immediate ranking update and
bounded table are local to the keyboard process; private bounded feedback
records go to the optional learning sink for persistence. The keyboard never
observes application text. Feedback affects only candidate order: geometry
eligibility and displayed geometry scores stay unchanged.

This mode deliberately trades hold-to-repeat for modifier gestures on character
keys. It is incompatible with the `-O` swipe-word output mode. Compose, modifier,
layout, navigation, Enter, and Tab keys retain their normal behavior. Space and
Backspace retain their normal behavior outside the immediate post-glide edit.

### Compose button

The default mobile international layout features a Compose button (`Cmp`)
which, when combined with another key, opens up a layout that offers variants
for that key. This is similar to functionality that other keyboards implemented
using a *long press* (wvkbd has no such notion, holding a key will repeat
it like on a physical keyboard).

For example, press Cmp + a to access variants with diacritics like á,à,â,ä, etc.. 

Most layouts also feature the following that are less obvious:

* Press Cmp + ``.`` to access more punctuation
* Press Cmp + ``-`` or ``,`` to access 'mathematical' symbols (+,-,=,etc)
* Press Cmp + ``'`` or ``0`` or ``9`` to access more brackets and quotes
* Press Cmp + ``q`` to access emojis

Last, but not least, pressing Cmp + space or Cmp + ⌨  or Cmp + Abc opens up an index that allows you to immediately jump to any
layout by name, even layouts not explicitly added to your layers on startup.

## Contribute

Any contributions are welcome, there are two ways to contribute, the first one is **preferred**:

1. [Sourcehut](https://git.sr.ht/~proycon/wvkbd) - Submit your patches using `git mail` to [~mil/sxmo-devel@lists.sr.ht](mailto:~mil/sxmo-devel@lists.sr.ht), follow [these contribution guidelines](https://sxmo.org/contribute/). Questions can also be asked on Sxmo's [mailing lists](https://sxmo.org/support/).
2. [Github](https://github.com/jjsullivan5196/wvkbd/) - Submit a pull request or open an issue *(legacy method)*

This project was started by [John Sullivan](https://jsullivan.cc/) and is
currently being maintained by the [Sxmo](https://sxmo.org) project, whose
maintainers will ensure both git remotes are kept in sync at all times.

For code contributions, please run `make format` (requires `clang-format`)
before sending a patch (opening a PR) and include as much relevant detail as
possible.

## Related projects

* [clickclack](https://git.sr.ht/~proycon/clickclack) - Audio/haptic feedback (standalone)
* [swipeGuess](https://git.sr.ht/~earboxer/swipeGuess) - Word-completion for swipe-typing
* [Sxmo](https://sxmo.org) - A hackable mobile interface environment for Linux phones that adopted wvkbd as its keyboard
* [svkbd](https://tools.suckless.org/x/svkbd/) - A similar project as wvkbd but for X11 rather than Wayland
* [squeekboard](https://gitlab.gnome.org/World/Phosh/squeekboard) - The virtual keyboard developed for the Librem5 (used
	by Phosh)
# Hold Space dictation

`--dictation-helper /absolute/path` enables platform dictation. A short
unmodified Space tap remains Space. Holding for 400 ms runs the helper and
shows Starting. The helper writes a single `R` byte to stdout after retaining
its first PCM sample; only that acknowledgment shows Listening. Silence is
valid captured audio. Release closes its standard input to finish. Moving off Space
before the hold starts cancels it. Touch cancellation or hiding the keyboard
terminates the helper. Modified Space retains its ordinary behavior.

The helper owns microphone capture, transcription, and ordinary text input.
It must stop recording on stdin EOF, finalize bounded pending text, and exit.
The helper writes `F` when capture stops, including automatic completion;
this shows Finishing and consumes the later finger release. SIGTERM means cancel.
Startup has a 20-second watchdog. The first `R` grants a five-minute speaking
allowance plus 40 seconds to finish; release or the first `F` starts its own
40-second finalization watchdog. Duplicate/late statuses cannot renew it.
The helper runs in its own process group: cancellation sends TERM and watchdog
expiry sends KILL to that group, including recorder descendants. Remaining
descendants are also killed before the finished helper is reaped.
Exit 0 shows Done; 2–8 respectively show Speech changed, Speech timeout,
Speech busy, Mic failed, Focus changed, Speech too slow, or Speech failed.
Exit 9 means finalized with a lexical recognition revision in already typed
context or an ambiguous boundary word: Done; check text. The latter
is retained rather than dropping possible new speech. Case/punctuation changes
alone do not trigger it.
Typed text is never rewritten. Unknown/signaled failure shows Dictation failed. Keyboard input waits for exit.
