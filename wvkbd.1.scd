wvkbd(1)

# NAME

wvkbd - on-screen virtual keyboard for wayland compositors using wlroots

# SYNOPSIS

wvkbd-mobintl [OPTIONS]...

*NOTE*: Your binary may have a different suffix depending on which layout you compiled.

# DESCRIPTION

This project aims to deliver a minimal but practically usable implementation of
a wlroots on-screen keyboard in legible C. This will _only_ be a keyboard, not
a feedback buzzer, led blinker, or anything that requires more than what's
needed to input text quickly. The end product should be a static codebase that
can be patched to add new features.

Drag the top-edge grab handle down to collapse the keyboard. The collapsed
handle stays at the bottom; tap it or drag it upward to restore the keys.
Gestures start on the full-width handle band and activate on matching release.
Vertical drags require 15 logical pixels. Expanded taps and short drags do not
collapse; a collapsed tap tolerates movement below that threshold.
Cancelled or horizontally out-of-band drags do not activate. The band reserves
30 logical pixels in both states. Expanded placement assumes no other bottom panel.

## OPTIONS

*--dictation-helper* /absolute/path
	Enable hold-Space dictation through a platform helper. A short unmodified
	Space tap stays Space; a 400 ms hold starts the helper and shows Starting.
	The helper writes R to stdout only after retaining its first PCM sample;
	that acknowledgment shows Listening.
	Release closes its stdin to stop capture and finalize text. Moving off Space
	before activation cancels. Touch cancellation or keyboard hiding sends
	SIGTERM to cancel. Modified Space is unchanged. The helper owns microphone,
	transcription and text insertion. F on stdout means capture ended and shows
	Finishing. Startup is bounded to 20 seconds; first R allows five minutes
	plus 40 seconds. Release or first F allows 40 seconds to finalize.
	Duplicate/late statuses cannot extend these bounds. The helper runs in its
	own process group; cancellation sends TERM and expiry sends KILL to that
	group, including recorder descendants. Remaining descendants are killed
	before the finished helper is reaped. Exit 0 shows Done;
	2–8 show Speech changed, Speech timeout, Speech busy, Mic failed,
	Focus changed, Speech too slow, or Speech failed. Other failures show
	Dictation failed. Exit 9 is a completion warning, Done; check text, for a
	lexical revision or ambiguous boundary word retained as possible
	new speech. Case/punctuation changes alone
	do not trigger it; typed text is never rewritten. Keyboard input waits for exit.

*-D*
	enable debug mode.

*-o*
	print pressed keys to standard output.

*-O*
	print intersected keys to standard output.

*--mod-swipe*
	Defer ordinary character keys until release. A tap types the character once;
	a short upward/downward swipe emits Control/Alt plus it, while a short
	predominantly rightward swipe emits Control and Alt together (Emacs C-M-)
	plus it. On a primary Latin layout, a continuing horizontal or diagonal path
	inserts the best of up to three ranked local dictionary matches by comparing
	its geometry to the current keys. A rightward modifier candidate can become a
	glide only after the same two-letter, travel, horizontal-span, and trace
	requirements, so crossing neighboring keys is normal. Before glide takeover,
	the rightward candidate shows =C-M-= in the popup; during glide tracing the
	popup is empty and crossed keys are highlighted. The matches cover the
	keyboard's top row; tapping one replaces the emitted word and Space. Releasing
	outside the pressed cell cancels selection, while returning before release
	restores it. Tapping an unused candidate cell dismisses the strip. The separate
	popup remains input-empty.
	Space remains a tap. Punctuation does not glide, but retains its tap and short
	Control/Alt/Control+Alt modifier-swipe behavior; an unrecognized qualified
	glide inserts nothing. Without a working private learning sink it shows =?=;
	with a working sink supplied via *--glide-learning-fd 3* it instead shows
	=Misswipe= and =Missing= choices for explicit local attribution. The next
	ordinary input clears either surface.
	A recognized word emits one trailing Space. Before another accepted keyboard
	input, plain Backspace retracts that word and its Space. An explicit Space is
	coalesced with the emitted separator, while ordinary punctuation replaces it.
	Tapping Shift or CapsLock preserves the pending separator decision for the
	following key.
	External cursor or hardware edits are not observable.
	With an armed private learning sink, selecting the second or third candidate
	demotes the emitted word for that glide immediately. Plain Backspace that
	retracts the complete emitted word and trailing Space does the same, including
	after selecting an alternate. The immediate ranking update and bounded table
	stay local to the keyboard process; private bounded feedback records go to the
	optional learning sink for persistence. The keyboard never observes application
	text. Feedback changes candidate order only, not geometry eligibility or
	displayed scores.
	The gesture threshold is the floor of 40% of the key height, with a 12-pixel
	minimum. Upward/downward gestures require twice as much vertical as horizontal
	movement; Control+Alt requires positive horizontal movement at least twice the
	absolute vertical movement. This option disables hold repeat for character
	keys and cannot be combined with *-O*.

*--glide-learning-fd 3*
	Send bounded private swipe-observation datagrams through inherited descriptor
	3. The descriptor must be a connected unnamed Unix datagram socket. It receives
	at most one bounded startup feedback snapshot, then only sends observations and
	feedback. Invalid or failed descriptors disable learning without affecting
	keyboard input.

*-l* _layers_
	comma separated list of layers in vertical/portrait mode.

*--landscape-layers* _layers_
	comma separated list of layers used in horizontal/landscape mode.

*--list-layers*
	prints a list of all available layers.

*-H* _pixels_
	Height of the keyboard in pixels, for vertical/portrait mode.

*-L* _pixels_
	Height of the keyboard in pixels, for horizontal/landscape mode

*--fn* _font_
	set font and size (e.g. DejaVu Sans 20)

*--hidden*
	Start hidden (send SIGUSR2 to show).

*--alpha* _int_
	Set alpha value (i.e. transparency) for all colors [0-255]
	
*--bg* _rrggbb|aa_ 
	Set color of background

*--fg* _rrggbb|aa_       
	Set color of keys

*--fg-sp* _rrggbb|aa_       
	Set color of special keys

*--press* _rrggbb|aa_       
	Set color of pressed keys

*--press-sp* _rrggbb|aa_       
	Set color of pressed special keys

*--swipe* _rrggbb|aa_       
	Set color of swiped keys

*--swipe-sp* _rrggbb|aa_       
	Set color of swiped special keys

*--text* _rrggbb|aa_       
	Set color text on keys

*--text-sp* _rrggbb|aa_       
	Set color text on special keys

*--version*
	Print version information

*-h*, *--help*
	Print usage help 


# SIGNALS

You can send signals to wvkbd to hide/show it (e.g. using _kill_(1) with _-s_):

*SIGUSR1*
	Fully hide the keyboard and its native visibility handle.

*SIGUSR2*
	Show the expanded keyboard and its native visibility control.

*SIGRTMIN*
	Toggle between fully hidden and expanded. A collapsed keyboard becomes fully
	hidden.

# COMPOSE BUTTON

The default mobile international layout features a Compose button (*Cmp*)
which, when combined with another key, opens up a layout that offers variants
for that key. This is similar to functionality that other keyboards implemented
using a *long press* (wvkbd has no such notion, holding a key will repeat
it like on a physical keyboard).

For example, press Cmp + a to access variants with diacritics like á,à,â,ä, etc.. 

Most layouts also feature the following that are less obvious:

- Press Cmp and . to access more punctuation
- Press Cmp and - or , to access 'mathematical' symbols (+,-,=,etc)
- Press Cmp and ' or 0 or 9 to access more brackets and quotes
- Press Cmp and q to access emojis

Last, but not least, pressing Cmp + space or Cmp + ⌨  or Cmp + Abc opens up an
index that allows you to immediately jump to any layout by name, even layouts
not explicitly added to your layers on startup.

# AUTHORS

Created by John Sullivan <jsullivan@csumb.edu>, maintained by the Sxmo project
<https://sxmo.org> in collaboration with other open source contributors. For
more information about wvkbd development, see <https://git.sr.ht/~proycon/wvkbd>
or <https://github.com/jjsullivan5196/wvkbd>.
