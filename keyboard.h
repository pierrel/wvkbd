#ifndef __KEYBOARD_H
#define __KEYBOARD_H

#include <stdint.h>

#include "drw.h"
#include "glide.h"

#define MAX_LAYERS 25

enum key_type;
enum key_modifier_type;
struct clr_scheme;
struct key;
struct layout;
struct kbd;
struct glide_learning_sink;

enum key_type {
    Pad = 0, // Padding, not a pressable key
    Code,    // A normal key emitting a keycode
    Mod,     // A modifier key
    Copy,   // Copy key, copies the unicode value specified in code (creates and
            // activates temporary keymap)
            // used for keys that are not part of the keymap
    Layout, // Layout switch to a specific layout
    BackLayer, // Layout switch to the alphabetical fallback
    NextLayer, // Layout switch to the next layout in the layers sequence
    Compose,   // Compose modifier key, switches to a specific associated layout
               // upon next keypress
    EndRow,    // Incidates the end of a key row
    Last,      // Indicated the end of a layout
};

/* Modifiers passed to the virtual_keyboard protocol. They are based on
 * wayland's wl_keyboard, which doesn't document them.
 */
enum key_modifier_type {
    NoMod = 0,
    Shift = 1,
    CapsLock = 2,
    Ctrl = 4,
    Alt = 8,
    Super = 64,
    AltGr = 128,
};

enum key_draw_type {
    None = 0,
    Unpress,
    Press,
    Swipe,
};

enum kbd_candidate_event {
    KbdCandidateMiss = 0,
    KbdCandidateDismissed,
    KbdCandidateClaimed,
    KbdCandidateOwned,
};

enum kbd_candidate_owner {
    KbdCandidateOwnerNone = 0,
    KbdCandidateOwnerTouch,
    KbdCandidateOwnerPointer,
};

struct clr_scheme {
    Color fg;
    Color bg;
    Color high;
    Color swipe;
    Color text;
    char *font;
    int rounding;
    PangoFontDescription *font_description;
};

struct key {
    const char *label;       // primary label
    const char *shift_label; // secondary label
    const double width;      // relative width (1.0)
    const enum key_type type;

    const uint32_t code; /* Key scancode or modifier name. See
                          * /usr/include/linux/input-event-codes.h for scancode
                          * names and this file for modifiers. XKB keycodes are
                          * offset by 8. */
    struct layout *layout; // pointer back to the parent layout that holds this
                           // key
    const uint32_t code_mod; /* modifier to force when this key is pressed */
    uint8_t scheme;          // index of the scheme to use
    bool reset_mod;          /* reset modifiers when clicked */

    // actual coordinates on the surface (pixels), will be computed
    // automatically for all keys
    uint32_t x, y, w, h;
};

struct layout {
    struct key *keys;
    const char *keymap_name;
    const char *name;
    bool abc; // is this an alphabetical/abjad layout or not? (i.e. something
              // that is a primary input layout)
    uint32_t keyheight; // absolute height (pixels)
};

struct kbd_candidate_session {
    size_t count;
    struct glide_match matches[GLIDE_MAX_MATCHES];
    uint8_t case_mods;
    enum kbd_candidate_owner owner;
    size_t pressed_slot;
    bool pressed_inside;
    int32_t touch_id;
    uint32_t pointer_button;
    bool learning_choices;
};

struct kbd {
    bool debug;

    struct layout *layout;
    struct clr_scheme *schemes;

    bool print;
    bool print_intersect;
    uint32_t w, h;
    double scale;
    double preferred_scale, preferred_fractional_scale;
    bool landscape;
    uint8_t mods;
    uint8_t compose;
    uint8_t glide_undo_count;
    size_t glide_trace_length;
    char glide_trace[GLIDE_MAX_TRACE + 1];
    size_t glide_word_length;
    char glide_word[GLIDE_MAX_WORD + 1];
    struct kbd_candidate_session candidates;
    struct glide_learning_sink *learning;
    struct key *last_press;
    struct key *last_swipe;
    struct layout *prevlayout; // the previous layout and its layer index
    size_t prev_layer_index;
    size_t layer_index;
    struct layout *last_abc_layout; // the last alphabetical layout to fall back
                                    // to (may be further away than prevlayout)
    size_t last_abc_index; // the layer index of the last alphabetical layout

    struct layout *layouts;
    enum layout_id *layers;
    enum layout_id *landscape_layers;

    struct drwsurf *surf;
    struct drwsurf *popup_surf;
    struct zwp_virtual_keyboard_v1 *vkbd;

    uint32_t last_popup_x, last_popup_y, last_popup_w, last_popup_h;
};

void draw_inset(struct drwsurf *ds, uint32_t x, uint32_t y, uint32_t width,
                uint32_t height, uint32_t border, Color color, int rounding);
void draw_over_inset(struct drwsurf *ds, uint32_t x, uint32_t y, uint32_t width,
                     uint32_t height, uint32_t border, Color color,
                     int rounding);

void kbd_init(struct kbd *kb, struct layout *layouts, char *layer_names_list,
              char *landscape_layer_names_list);
void kbd_init_layout(struct layout *l, uint32_t width, uint32_t height);
struct key *kbd_get_key(struct kbd *kb, uint32_t x, uint32_t y);
size_t kbd_get_layer_index(struct kbd *kb, struct layout *l);
void kbd_unpress_key(struct kbd *kb, uint32_t time);
void kbd_release_key(struct kbd *kb, uint32_t time);
void kbd_motion_key(struct kbd *kb, uint32_t time, uint32_t x, uint32_t y);
void kbd_press_key(struct kbd *kb, struct key *k, uint32_t time);
void kbd_activate_key(struct kbd *kb, struct key *k, uint32_t time,
                      uint8_t transient_modifier);
void kbd_print_key_stdout(struct kbd *kb, struct key *k);
void kbd_clear_last_popup(struct kbd *kb);
void kbd_draw_key(struct kbd *kb, struct key *k, enum key_draw_type);
void kbd_show_key_status(struct kbd *kb, struct key *k, const char *label);
void kbd_show_key_feedback(struct kbd *kb, struct key *k, const char *prefix);
void kbd_show_popup_feedback(struct kbd *kb, struct key *k, const char *label);
void kbd_clear_key_feedback(struct kbd *kb, struct key *k);
bool kbd_glide_letter(struct kbd *kb, const struct key *key, char *letter);
bool kbd_glide_geometry(const struct kbd *kb, struct glide_geometry *geometry);
bool kbd_key_changes_interpretation(const struct kbd *kb,
                                    const struct key *key);
bool kbd_commit_glide_result(struct kbd *kb, const struct glide_result *result,
                             const char *trace, size_t trace_length,
                             uint32_t time);
enum kbd_candidate_event kbd_candidate_touch_down(struct kbd *kb, int32_t id,
                                                  int32_t x, int32_t y);
enum kbd_candidate_event kbd_candidate_touch_motion(struct kbd *kb, int32_t id,
                                                    int32_t x, int32_t y);
enum kbd_candidate_event kbd_candidate_touch_up(struct kbd *kb, int32_t id,
                                                uint32_t time);
enum kbd_candidate_event kbd_candidate_pointer_button(struct kbd *kb,
                                                      uint32_t button,
                                                      bool pressed, int32_t x,
                                                      int32_t y, uint32_t time);
enum kbd_candidate_event kbd_candidate_pointer_motion(struct kbd *kb, int32_t x,
                                                      int32_t y);
void kbd_clear_candidates(struct kbd *kb);
void kbd_show_learning_choices(struct kbd *kb);
bool kbd_begin_glide_followup(struct kbd *kb, const struct key *key,
                              uint32_t time);
void kbd_clear_glide_undo(struct kbd *kb);
void kbd_draw_layout(struct kbd *kb);
void kbd_resize(struct kbd *kb, struct layout *layouts, uint8_t layoutcount);
uint8_t kbd_get_rows(struct layout *l);
double kbd_get_row_length(struct key *k);
void kbd_next_layer(struct kbd *kb, struct key *k, bool invert);
void kbd_switch_layout(struct kbd *kb, struct layout *l, size_t layer_index);

void create_and_upload_keymap(struct kbd *kb, const char *name,
                              uint32_t comp_unichr, uint32_t comp_shift_unichr);

#ifndef LAYOUT
#error "make sure to define LAYOUT"
#endif
#include LAYOUT
#endif
