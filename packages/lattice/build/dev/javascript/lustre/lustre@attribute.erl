-module(lustre@attribute).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([attribute/2, property/2, class/1, none/0, accesskey/1, autocapitalize/1, autocorrect/1, autofocus/1, classes/1, closedby/1, command/1, commandfor/1, contenteditable/1, data/2, dir/1, draggable/1, enterkeyhint/1, hidden/1, id/1, inert/1, inputmode/1, is/1, itemid/1, itemprop/1, itemscope/1, itemtype/1, lang/1, nonce/1, popover/1, spellcheck/1, style/2, styles/1, tabindex/1, title/1, translate/1, writingsuggestions/1, open/1, cite/1, href/1, target/1, download/1, ping/1, rel/1, hreflang/1, referrerpolicy/1, as_/1, blocking/1, integrity/1, alt/1, src/1, srcset/1, sizes/1, crossorigin/1, usemap/1, ismap/1, width/1, height/1, decoding/1, loading/1, fetchpriority/1, accept_charset/1, action/1, enctype/1, method/1, novalidate/1, accept/1, alpha/1, autocomplete/1, checked/1, default_checked/1, colorspace/1, cols/1, dirname/1, disabled/1, for/1, form/1, formaction/1, formenctype/1, formmethod/1, formnovalidate/1, formtarget/1, list/1, max/1, maxlength/1, min/1, minlength/1, multiple/1, name/1, pattern/1, placeholder/1, popovertarget/1, popovertargetaction/1, readonly/1, required/1, rows/1, selected/1, default_selected/1, size/1, step/1, type_/1, value/1, default_value/1, http_equiv/1, content/1, charset/1, media/1, autoplay/1, controls/1, loop/1, muted/1, playsinline/1, poster/1, preload/1, shadowrootmode/1, shadowrootdelegatesfocus/1, shadowrootclonable/1, shadowrootserializable/1, abbr/1, colspan/1, headers/1, rowspan/1, span/1, scope/1, datetime/1, aria/2, role/1, aria_activedescendant/1, aria_atomic/1, aria_autocomplete/1, aria_braillelabel/1, aria_brailleroledescription/1, aria_busy/1, aria_checked/1, aria_colcount/1, aria_colindex/1, aria_colindextext/1, aria_colspan/1, aria_controls/1, aria_current/1, aria_describedby/1, aria_description/1, aria_details/1, aria_disabled/1, aria_errormessage/1, aria_expanded/1, aria_flowto/1, aria_haspopup/1, aria_hidden/1, aria_invalid/1, aria_keyshortcuts/1, aria_label/1, aria_labelledby/1, aria_level/1, aria_live/1, aria_modal/1, aria_multiline/1, aria_multiselectable/1, aria_orientation/1, aria_owns/1, aria_placeholder/1, aria_posinset/1, aria_pressed/1, aria_readonly/1, aria_relevant/1, aria_required/1, aria_roledescription/1, aria_rowcount/1, aria_rowindex/1, aria_rowindextext/1, aria_rowspan/1, aria_selected/1, aria_setsize/1, aria_sort/1, aria_valuemax/1, aria_valuemin/1, aria_valuenow/1, aria_valuetext/1, accumulate/1, additive/1, alignment_baseline/1, amplitude/1, attribute_name/1, attribute_type/1, azimuth/1, base_frequency/2, baseline_shift/1, 'begin'/1, bias/1, by/1, calc_mode/1, clip/1, clip_path_units/1, clip_path/1, clip_rule/1, color/1, color_interpolation/1, color_interpolation_filters/1, cursor/1, cx/1, cy/1, d/1, diffuse_constant/1, direction/1, display/1, divisor/1, dominant_baseline/1, dur/1, dx/1, dy/1, e/1, edge_mode/1, elevation/1, 'end'/1, exponent/1, fill/1, fill_opacity/1, fill_rule/1, filter/1, filter_units/1, flood_color/1, flood_opacity/1, font_family/1, font_size/1, font_size_adjust/1, font_stretch/1, font_style/1, font_variant/1, font_weight/1, font_width/1, fr/1, from/1, fx/1, fy/1, glyph_orientation_horizontal/1, glyph_orientation_vertical/1, gradient_transform/1, gradient_units/1, image_rendering/1, in_/1, in2/1, intercept/1, k1/1, k2/1, k3/1, k4/1, kernel_matrix/1, kernel_unit_length/1, key_points/1, key_splines/1, key_times/1, length_adjust/1, letter_spacing/1, lighting_color/1, limiting_cone_angle/1, marker_end/1, marker_mid/1, marker_start/1, marker_height/1, marker_units/1, marker_width/1, mask/1, mask_content_units/1, mask_units/1, mode/1, num_octaves/1, offset/1, opacity/1, operator/1, order/1, orient/1, origin/1, overflow/1, paint_order/1, path/1, path_length/1, pattern_content_units/1, pattern_transform/1, pattern_units/1, pointer_events/1, points/1, points_at_x/1, points_at_y/1, points_at_z/1, preserve_alpha/1, preserve_aspect_ratio/1, primitive_units/1, r/1, radius/2, ref_x/1, ref_y/1, repeat_count/1, repeat_dur/1, required_extensions/1, required_features/1, restart/1, result/1, rotate/1, rx/1, ry/1, scale/1, seed/1, shape_rendering/1, side/1, slope/1, spacing/1, specular_constant/1, specular_exponent/1, spread_method/1, start_offset/1, std_deviation/2, stitch_tiles/1, stop_color/1, stop_opacity/1, stroke/1, stroke_dasharray/1, stroke_dashoffset/1, stroke_linecap/1, stroke_linejoin/1, stroke_miterlimit/1, stroke_opacity/1, stroke_width/1, surface_scale/1, system_language/1, table_values/1, target_x/1, target_y/1, text_anchor/1, text_decoration/1, text_overflow/1, text_rendering/1, text_length/1, to/1, transform/1, transform_origin/1, unicode_bidi/1, values/1, vector_effect/1, version/1, view_box/4, visibility/1, white_space/1, word_spacing/1, writing_mode/1, x/1, x1/1, x2/1, x_channel_selector/1, y/1, y1/1, y2/1, y_channel_selector/1, z/1]).

-spec attribute(binary(), binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Create an HTML attribute. This is like saying `element.setAttribute(\"class\", \"wibble\")`
 in JavaScript. Attributes will be rendered when calling [`element.to_string`](./element.html#to_string).

 > **Note**: there is a subtle difference between attributes and properties. You
 > can read more about the implications of this
 > [here](https://github.com/lustre-labs/lustre/blob/main/pages/hints/attributes-vs-properties.md).
").
attribute(Name, Value) ->
    lustre@vdom@vattr:attribute(Name, Value).

-spec property(binary(), gleam@json:json()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Create a DOM property. This is like saying `element.className = \"wibble\"` in
 JavaScript. Properties will be **not** be rendered when calling
 [`element.to_string`](./element.html#to_string).

 > **Note**: there is a subtle difference between attributes and properties. You
 > can read more about the implications of this
 > [here](https://github.com/lustre-labs/lustre/blob/main/pages/hints/attributes-vs-properties.md).
").
property(Name, Value) ->
    lustre@vdom@vattr:property(Name, Value).

-spec boolean_attribute(binary(), boolean()) -> lustre@vdom@vattr:attribute(any()).
boolean_attribute(Name, Value) ->
    case Value of
        true ->
            attribute(Name, ~"");

        false ->
            property(Name, gleam@json:bool(false))
    end.

-spec class(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A class is a non-unique identifier for an element primarily used for styling
 purposes. You can provide multiple classes as a space-separated list and any
 style rules that apply to any of the classes will be applied to the element.

 To conditionally toggle classes on and off, you can use the [`classes`](#classes)
 function instead.

 > **Note**: unlike most attributes, multiple `class` attributes are merged
 > with any existing other classes on an element. Classes added _later_ in the
 > list will override classes added earlier.
").
class(Name) ->
    attribute(~"class", Name).

-spec none() -> lustre@vdom@vattr:attribute(any()).
-doc(~" Create an empty attribute. This is not added to the DOM and not rendered when
 calling [`element.to_string`](./element.html#to_string), but it is useful for
 _conditionally_ adding attributes to an element.
").
none() ->
    class(~"").

-spec accesskey(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Defines a shortcut key to activate or focus the element. Multiple options
 may be provided as a set of space-separated characters that are exactly one
 code point each.

 The way to activate the access key depends on the browser and its platform:

 |         | Windows           | Linux               | Mac OS              |
 |---------|-------------------|---------------------|---------------------|
 | Firefox | Alt + Shift + key | Alt + Shift + key   | Ctrl + Option + key |
 | Chrome  | Alt + key         | Ctrl + Option + key | Ctrl + Option + key |
 | Safari  |                   |                     | Ctrl + Option + key |
").
accesskey(Key) ->
    attribute(~"accesskey", Key).

-spec autocapitalize(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Controls whether text input is automatically capitalised. The following values
 are accepted:

 | Value        | Mode       |
 |--------------|------------|
 | \"\"           | default    |
 | \"none\"       | none       |
 | \"off\"        |            |
 | \"sentences\"  | sentences  |
 | \"on\"         |            |
 | \"words\"      | words      |
 | \"characters\" | characters |

 The autocapitalisation processing model is based on the following five modes:

 - **default**: The user agent and input method should make their own determination
   of whether or not to enable autocapitalization.

 - **none**: No autocapitalisation should be applied (all letters should default
   to lowercase).

 - **sentences**: The first letter of each sentence should default to a capital
   letter; all other letters should default to lowercase.

 - **words**: The first letter of each word should default to a capital letter;
   all other letters should default to lowercase.

 - **characters**: All letters should default to uppercase.
").
autocapitalize(Value) ->
    attribute(~"autocapitalize", Value).

-spec autocorrect(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Controls whether the user agent may automatically correct misspelled words
 while typing. Whether or not spelling is corrected is left up to the user
 agent and may also depend on the user's settings.

 When disabled the user agent is **never** allowed to correct spelling.
").
autocorrect(Enabled) ->
    boolean_attribute(~"autocorrect", Enabled).

-spec autofocus(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" For server-rendered HTML, this attribute controls whether an element should
 be focused when the page first loads.

 > **Note**: Lustre's runtime augments that native behaviour of this attribute.
 > Whenever it is toggled true, the element will be automatically focused even
 > if it already exists in the DOM.
").
autofocus(Should_autofocus) ->
    boolean_attribute(~"autofocus", Should_autofocus).

-spec do_classes(list({binary(), boolean()}), binary()) -> binary().
do_classes(Names, Class) ->
    case Names of
        [] ->
            Class;

        [{Name, true} | Rest] ->
            <<<<<<Class/binary, Name/binary>>/binary, " "/utf8>>/binary, (do_classes(Rest, Class))/binary>>;

        [{_, false} | Rest@1] ->
            do_classes(Rest@1, Class)
    end.

-spec classes(list({binary(), boolean()})) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A class is a non-unique identifier for an element primarily used for styling
 purposes. You can provide multiple classes as a space-separated list and any
 style rules that apply to any of the classes will be applied to the element.
 This function allows you to conditionally toggle classes on and off.

 > **Note**: unlike most attributes, multiple `class` attributes are merged
 > with any existing other classes on an element. Classes added _later_ in the
 > list will override classes added earlier.
").
classes(Names) ->
    class(do_classes(Names, ~"")).

-spec closedby(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the user actions that can close a `<dialog>` element.

 | Value          | Description                                                                                       |
 |----------------|---------------------------------------------------------------------------------------------------|
 | \"any\"          | The dialog can be closed with any method.                                                         |
 | \"closerequest\" | The dialog can be closed with a platform-specific user action or a developer-specified mechanism. |
 | \"none\"         | The dialog can be closed with a developer-specified mechanism.                                    |
").
closedby(Value) ->
    attribute(~"closedby", Value).

-spec command(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the action to be performed on the dialog or popover referenced by
 the `commandfor` attribute.

 The attribute is supported by the `<button>` element.

 | Value            | Description                                                    |
 |------------------|----------------------------------------------------------------|
 | \"show-modal\"     | Opens a `<dialog>` as a modal.                                 |
 | \"close\"          | Closes a `<dialog>`.                                           |
 | \"request-close\"  | Triggers a `cancel` event on a `<dialog>`.                     |
 | \"show-popover\"   | Shows a popover.                                               |
 | \"hide-popover\"   | Hides a popover.                                               |
 | \"toggle-popover\" | Toggles the visibility of a popover.                           |
").
command(Value) ->
    attribute(~"command", Value).

-spec commandfor(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" References the ID of the element that receives the command specified by
 the `command` attribute.

 The attribute is supported by the `<button>` element.
 ").
commandfor(Value) ->
    attribute(~"commandfor", Value).

-spec contenteditable(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates whether the element's content is editable by the user, allowing them
 to modify the HTML content directly. The following values are accepted:

 | Value            | Description                                           |
 |------------------|-------------------------------------------------------|
 | \"true\"           | The element is editable.                              |
 | \"\"               |                                                       |
 | \"false\"          | The element is not editable.                          |
 | \"plaintext-only\" | The element is editable without rich text formatting. |

 > **Note**: setting the value to an empty string does *not* disable this
 > attribute, and is instead equivalent to setting it to `\"true\"`!
").
contenteditable(Is_editable) ->
    attribute(~"contenteditable", Is_editable).

-spec data(binary(), binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Add a `data-*` attribute to an HTML element. The key will be prefixed by
 `\"data-\"`, and accessible from JavaScript or in Gleam decoders under the
 path `element.dataset.key` where `key` is the key you provide to this
 function.
").
data(Key, Value) ->
    attribute(<<"data-"/utf8, Key/binary>>, Value).

-spec dir(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the text direction of the element's content. The following values
 are accepted:

 | Value  | Description                                                          |
 |--------|----------------------------------------------------------------------|
 | \"ltr\"  | The element's content is left-to-right.                              |
 | \"rtl\"  | The element's content is right-to-left.                              |
 | \"auto\" | The element's content direction is determined by the content itself. |

 > **Note**: the `\"auto\"` value should only be used as a last resort in cases
 > where the content's direction is truly unknown. The heuristic used by
 > browsers is naive and only considers the first character available that
 > indicates the direction.
").
dir(Direction) ->
    attribute(~"dir", Direction).

-spec draggable(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates whether the element can be dragged as part of the HTML drag-and-drop
 API.
").
draggable(Is_draggable) ->
    attribute(~"draggable", case Is_draggable of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec enterkeyhint(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies what action label (or potentially icon) to present for the \"enter\"
 key on virtual keyboards such as mobile devices. The following values are
 accepted:

 | Value      | Example        |
 |------------|----------------|
 | \"enter\"    | \"return\", \"↵\"  |
 | \"done\"     | \"done\", \"✅\"   |
 | \"go\"       | \"go\"           |
 | \"next\"     | \"next\"         |
 | \"previous\" | \"return\"       |
 | \"search\"   | \"search\", \"🔍\" |
 | \"send\"     | \"send\"         |

 The examples listed are demonstrative and may not be the actual labels used
 by user agents. When unspecified or invalid, the user agent may use contextual
 information such as the type of an input to determine the label.
").
enterkeyhint(Value) ->
    attribute(~"enterkeyhint", Value).

-spec hidden(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates whether the element is relevant to the page's current state. A
 hidden element is not visible to the user and is inaccessible to assistive
 technologies such as screen readers. This makes it unsuitable for simple
 presentation purposes, but it can be useful for example to render something
 that may be made visible later.
").
hidden(Is_hidden) ->
    boolean_attribute(~"hidden", Is_hidden).

-spec id(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The `\"id\"` attribute is used to uniquely identify a single element within a
 document. It can be used to reference the element in CSS with the selector
 `#id`, in JavaScript with `document.getElementById(\"id\")`, or by anchors on
 the same page with the URL `\"#id\"`.
").
id(Value) ->
    attribute(~"id", Value).

-spec inert(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Marks the element as inert, meaning it is not currently interactive and does
 not receive user input. For sighted users, it's common to style inert elements
 in a way that makes them visually distinct from active elements, such as by
 greying them out: this can help avoid confusion for users who may not otherwise
 know the content they are looking at is inactive.
").
inert(Is_inert) ->
    boolean_attribute(~"inert", Is_inert).

-spec inputmode(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Hints to the user agent about what type of virtual keyboard to display when
 the user interacts with the element. The following values are accepted:

 | Value        | Description                                                   |
 |--------------|---------------------------------------------------------------|
 | \"none\"       | No virtual keyboard should be displayed.                      |
 | \"text\"       | A standard text input keyboard.                               |
 | \"decimal\"    | A numeric keyboard with locale-appropriate separator.         |
 | \"numeric\"    | A numeric keyboard.                                           |
 | \"tel\"        | A telephone keypad including \"#\" and \"*\".                     |
 | \"email\"      | A keyboard for entering email addresses including \"@\" and \".\" |
 | \"url\"        | A keyboard for entering URLs including \"/\" and \".\".           |
 | \"search\"     | A keyboard for entering search queries should be shown.       |

 The `\"none\"` value should only be used in cases where you are rendering a
 custom input method, otherwise the user will not be able to enter any text!
").
inputmode(Value) ->
    attribute(~"inputmode", Value).

-spec is(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the [customised built-in element](https://html.spec.whatwg.org/#customized-built-in-element)
 to be used in place of the native element this attribute is applied to.
").
is(Value) ->
    attribute(~"is", Value).

-spec itemid(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Used as part of the [Microdata](https://schema.org/docs/gs.html) format to
 specify the global unique identifier of an item, for example books that are
 identifiable by their ISBN.
").
itemid(Id) ->
    attribute(~"itemid", Id).

-spec itemprop(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Used as part of the [Microdata](https://schema.org/docs/gs.html) format to
 specify that the content of the element is to be treated as a value of the
 given property name.
").
itemprop(Name) ->
    attribute(~"itemprop", Name).

-spec itemscope(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Used as part of the [Microdata](https://schema.org/docs/gs.html) format to
 indicate that the element and its descendants form a single item of key-value
 data.
").
itemscope(Has_scope) ->
    boolean_attribute(~"itemscope", Has_scope).

-spec itemtype(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Used as part of the [Microdata](https://schema.org/docs/gs.html) format to
 specify the type of item being described. This is a URL that points to
 a schema containing the vocabulary used for an item's key-value pairs, such
 as a schema.org type.
").
itemtype(Url) ->
    attribute(~"itemtype", Url).

-spec lang(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the language of the element's content and the language of any of
 this element's attributes that contain text. The `\"lang\"` attribute applies
 to the element itself and all of its descendants, unless overridden by
 another `\"lang\"` attribute on a descendant element.

 The value must be a valid [BCP 47 language tag](https://tools.ietf.org/html/bcp47).
").
lang(Language) ->
    attribute(~"lang", Language).

-spec nonce(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A cryptographic nonce used by CSP (Content Security Policy) to allow or
 deny the fetch of a given resource.
").
nonce(Value) ->
    attribute(~"nonce", Value).

-spec popover(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies that the element should be treated as a popover, rendering it in
 the top-layer above all other content when the popover is active. The following
 values are accepted:

 | Value        | Description                                    |
 |--------------|------------------------------------------------|
 | \"auto\"       | Closes other popovers when opened.             |
 | \"\"           |                                                |
 | \"manual\"     | Does not close other popovers when opened.     |
 | \"hint\"       | Closes only other \"hint\" popovers when opened. |

 All modes except `\"manual\"` support \"light dismiss\" letting the user close
 the popover by clicking outside of it, as well as respond to close requests
 letting the user dismiss a popover by pressing the \"escape\" key or by using
 the dismiss gesture on any assistive technology.

 Popovers can be triggered either programmatically through the `showPopover()`
 method, or by assigning an [`id`](#id) to the element and including the
 [`popovertarget`](#popovertarget) attribute on the element that should trigger
 the popover.
").
popover(Value) ->
    attribute(~"popover", Value).

-spec spellcheck(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates whether the element's content should be checked for spelling errors.
 This typically only applies to inputs and textareas, or elements that are
 [`contenteditable`](#contenteditable).
").
spellcheck(Should_check) ->
    attribute(~"spellcheck", case Should_check of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec style(binary(), binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Provide a single property name and value to be used as inline styles for the
 element. If either the property name or value is empty, this attribute will
 be ignored.

 > **Note**: unlike most attributes, multiple `style` attributes are merged
 > with any existing other styles on an element. Styles added _later_ in the
 > list will override styles added earlier.
").
style(Property, Value) ->
    case {Property, Value} of
        {~"", _} ->
            class(~"");

        {_, ~""} ->
            class(~"");

        {_, _} ->
            attribute(~"style", <<<<<<Property/binary, ":"/utf8>>/binary, Value/binary>>/binary, ";"/utf8>>)
    end.

-spec do_styles(list({binary(), binary()}), binary()) -> binary().
do_styles(Properties, Styles) ->
    case Properties of
        [] ->
            Styles;

        [{~"", _} | Rest] ->
            do_styles(Rest, Styles);

        [{_, ~""} | Rest] ->
            do_styles(Rest, Styles);

        [{Name, Value} | Rest@1] ->
            do_styles(Rest@1, <<<<<<<<Styles/binary, Name/binary>>/binary, ":"/utf8>>/binary, Value/binary>>/binary, ";"/utf8>>)
    end.

-spec styles(list({binary(), binary()})) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Provide a list of property-value pairs to be used as inline styles for the
 element. Empty properties or values are omitted from the final style string.

 > **Note**: unlike most attributes, multiple `styles` attributes are merged
 > with any existing other styles on an element. Styles added _later_ in the
 > list will override styles added earlier.
").
styles(Properties) ->
    attribute(~"style", do_styles(Properties, ~"")).

-spec tabindex(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the tabbing order of the element. If an element is not typically
 focusable, such as a `<div>`, it will be made focusable when this attribute
 is set.

 Any integer value is accepted, but the following values are recommended:

 - `-1`: indicates the element may receive focus, but should not be sequentially
   focusable. The user agent may choose to ignore this preference if, for
   example, the user agent is a screen reader.

 - `0`: indicates the element may receive focus and should be placed in the
   sequential focus order in the order it appears in the DOM.

 - any positive integer: indicates the element should be placed in the sequential
   focus order relative to other elements with a positive tabindex.

 Values other than `0` and `-1` are generally not recommended as managing
 the relative order of focusable elements can be difficult and error-prone.
").
tabindex(Index) ->
    attribute(~"tabindex", erlang:integer_to_binary(Index)).

-spec title(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Annotate an element with additional information that may be suitable as a
 tooltip, such as a description of a link or image.

 It is **not** recommended to use the `title` attribute as a way of providing
 accessibility information to assistive technologies. User agents often do not
 expose the `title` attribute to keyboard-only users or touch devices, for
 example.
").
title(Text) ->
    attribute(~"title", Text).

-spec translate(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Controls whether an element's content may be translated by the user agent
 when the page is localised. This includes both the element's text content
 and some of its attributes:

 | Attribute   | Element(s)                                 |
 |-------------|--------------------------------------------|
 | abbr        | th                                         |
 | alt         | area, img, input                           |
 | content     | meta                                       |
 | download    | a, area                                    |
 | label       | optgroup, option, track                    |
 | lang        | *                                          |
 | placeholder | input, textarea                            |
 | srcdoc      | iframe                                     |
 | title       | *                                          |
 | style       | *                                          |
 | value       | input (with type=\"button\" or type=\"reset\") |
").
translate(Should_translate) ->
    attribute(~"translate", case Should_translate of
        true ->
            ~"yes";

        false ->
            ~"no"
    end).

-spec writingsuggestions(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates if writing suggestions should be enabled for this element.
").
writingsuggestions(Enabled) ->
    attribute(~"writingsuggestions", case Enabled of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec open(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates whether the details element is open or closed.
").
open(Is_open) ->
    boolean_attribute(~"open", Is_open).

-spec cite(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Links to the source of a quotation provided in a `<blockquote>` or `<q>`
 element. Its value should be a valid URL.
 ").
cite(Value) ->
    attribute(~"cite", Value).

-spec href(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the URL of a linked resource. This attribute can be used on various
 elements to create hyperlinks or to load resources.
").
href(Url) ->
    attribute(~"href", Url).

-spec target(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies where to display the linked resource or where to open the link.
 The following values are accepted:

 | Value     | Description                                             |
 |-----------|---------------------------------------------------------|
 | \"_self\"   | Open in the same frame/window (default)                 |
 | \"_blank\"  | Open in a new window or tab                             |
 | \"_parent\" | Open in the parent frame                                |
 | \"_top\"    | Open in the full body of the window                     |
 | framename | Open in a named frame                                   |

 > **Note**: consider against using `\"_blank\"` for links to external sites as it
 > removes user control over their browsing experience.
").
target(Value) ->
    attribute(~"target", Value).

-spec download(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates that the linked resource should be downloaded rather than displayed.
 When provided with a value, it suggests a filename for the downloaded file.
").
download(Filename) ->
    attribute(~"download", Filename).

-spec ping(list(binary())) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Provides a space-separated list of URLs that will be notified if the user
 follows the hyperlink. These URLs will receive POST requests with bodies
 of type `ping/1.0`.
").
ping(Urls) ->
    attribute(~"ping", gleam@string:join(Urls, ~" ")).

-spec rel(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the relationship between the current document and the linked resource.
 Multiple relationship values can be provided as a space-separated list.
").
rel(Value) ->
    attribute(~"rel", Value).

-spec hreflang(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the language of the linked resource. The value must be a valid
 [BCP 47 language tag](https://tools.ietf.org/html/bcp47).
").
hreflang(Language) ->
    attribute(~"hreflang", Language).

-spec referrerpolicy(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the referrer policy for fetches initiated by the element. The
 following values are accepted:

 | Value                              | Description                                           |
 |-----------------------------------|--------------------------------------------------------|
 | \"no-referrer\"                     | No Referer header is sent                              |
 | \"no-referrer-when-downgrade\"      | Only send Referer for same-origin or more secure       |
 | \"origin\"                          | Send only the origin part of the URL                   |
 | \"origin-when-cross-origin\"        | Full URL for same-origin, origin only for cross-origin |
 | \"same-origin\"                     | Only send Referer for same-origin requests             |
 | \"strict-origin\"                   | Like origin, but only to equally secure destinations   |
 | \"strict-origin-when-cross-origin\" | Default policy with varying levels of restriction      |
 | \"unsafe-url\"                      | Always send the full URL                               |
").
referrerpolicy(Value) ->
    attribute(~"referrerpolicy", Value).

-spec as_(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the type of the resource being linked to, which is necessary for
 request matching, application of correct content security policy, and setting
 of correct Accept request header.

 > **Note**: this attribute is required when rel=\"preload\" has been set on the
 > `<link>` element, optional when `rel=\"modulepreload\"` has been set, and
 > otherwise should not be used.

 | Value      | Applies to                       |
 |------------|----------------------------------|
 | \"audio\"    | `<audio>`                        |
 | \"document\" | `<iframe>`, `<frame>`            |
 | \"embed\"    | `<embed>`                        |
 | \"fetch\"    | fetch, XHR                       |
 | \"font\"     | CSS @font-face                   |
 | \"image\"    | `<img>`, `<image>`, `<picture>`  |
 | \"object\"   | `<object>`                       |
 | \"script\"   | `<script>`, Worker importScripts |
 | \"style\"    | `<link rel=\"stylesheet\">`        |
 | \"video\"    | `<video>`                        |
 | \"worker\"   | Worker, SharedWorker             |
").
as_(Value) ->
    attribute(~"as", Value).

-spec blocking(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" This attribute explicitly indicates that certain operations should be blocked
 until specific conditions are met. It must only be used when the rel attribute
 contains the expect or stylesheet keywords. With `rel=\"expect\"`, it indicates
 that operations should be blocked until a specific DOM node has been parsed.
 With `rel=\"stylesheet\"`, it indicates that operations should be blocked until
 an external stylesheet and its critical subresources have been fetched and
 applied to the document.
").
blocking(Value) ->
    attribute(~"blocking", case Value of
        true ->
            ~"render";

        false ->
            ~""
    end).

-spec integrity(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Provides a base64-encoded hash of the resource being linked to. This is used
 by the browser to verify that a fetched resource has not been tampered with.

 > **Note**: this attribute is only meaningful on `<link>` elements with either
 > `rel=\"stylesheet\"`, `rel=\"preload\"`, or `rel=\"modulepreload\"`. It may also
 > be used on `<script>` elements.
").
integrity(Hash) ->
    attribute(~"integrity", Hash).

-spec alt(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies text that should be displayed when the image cannot be rendered.
 This attribute is essential for accessibility, providing context about the
 image to users who cannot see it, including those using screen readers.
").
alt(Text) ->
    attribute(~"alt", Text).

-spec src(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the URL of an image or resource to be used.
").
src(Url) ->
    attribute(~"src", Url).

-spec srcset(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies a set of image sources for different display scenarios. This allows
 browsers to choose the most appropriate image based on factors like screen
 resolution and viewport size.
").
srcset(Sources) ->
    attribute(~"srcset", Sources).

-spec sizes(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Used with `srcset` to define the size of images in different layout scenarios.
 Helps the browser select the most appropriate image source.
").
sizes(Value) ->
    attribute(~"sizes", Value).

-spec crossorigin(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Configures the CORS (Cross-Origin Resource Sharing) settings for the element.
 Valid values are \"anonymous\" and \"use-credentials\".
").
crossorigin(Value) ->
    attribute(~"crossorigin", Value).

-spec usemap(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the name of an image map to be used with the image.
").
usemap(Value) ->
    attribute(~"usemap", Value).

-spec ismap(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates that the image is a server-side image map. When a user clicks on the
 image, the coordinates of the click are sent to the server.
").
ismap(Is_map) ->
    boolean_attribute(~"ismap", Is_map).

-spec width(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the width of the element in pixels.
").
width(Value) ->
    attribute(~"width", erlang:integer_to_binary(Value)).

-spec height(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the height of the element in pixels.
").
height(Value) ->
    attribute(~"height", erlang:integer_to_binary(Value)).

-spec decoding(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Provides a hint about how the image should be decoded. Valid values are
 \"sync\", \"async\", and \"auto\".
").
decoding(Value) ->
    attribute(~"decoding", Value).

-spec loading(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates how the browser should load the image. Valid values are \"eager\"
 (load immediately) and \"lazy\" (defer loading until needed).
").
loading(Value) ->
    attribute(~"loading", Value).

-spec fetchpriority(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Sets the priority for fetches initiated by the element. Valid values are
 \"high\", \"low\", and \"auto\".
").
fetchpriority(Value) ->
    attribute(~"fetchpriority", Value).

-spec accept_charset(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the character encodings to be used for form submission. This allows
 servers to know how to interpret the form data. Multiple encodings can be
 specified as a space-separated list.
").
accept_charset(Charsets) ->
    attribute(~"accept-charset", Charsets).

-spec action(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the URL to which the form's data should be sent when submitted.
 This can be overridden by formaction attributes on submit buttons.
").
action(Url) ->
    attribute(~"action", Url).

-spec enctype(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies how form data should be encoded before sending it to the server.
 Valid values include:

 | Value                               | Description                           |
 |-------------------------------------|---------------------------------------|
 | \"application/x-www-form-urlencoded\" | Default encoding (spaces as +, etc.)  |
 | \"multipart/form-data\"               | Required for file uploads             |
 | \"text/plain\"                        | Simple encoding with minimal escaping  |
").
enctype(Encoding_type) ->
    attribute(~"enctype", Encoding_type).

-spec method(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the HTTP method to use when submitting the form. Common values are:

 | Value    | Description                                              |
 |----------|----------------------------------------------------------|
 | \"get\"    | Appends form data to URL (default)                       |
 | \"post\"   | Sends form data in the body of the HTTP request          |
 | \"dialog\" | Closes a dialog if the form is inside one                |
").
method(Http_method) ->
    attribute(~"method", Http_method).

-spec novalidate(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" When present, indicates that the form should not be validated when submitted.
 This allows submission of forms with invalid or incomplete data.
").
novalidate(Disable_validation) ->
    boolean_attribute(~"novalidate", Disable_validation).

-spec accept(list(binary())) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A hint for the user agent about what file types are expected to be submitted.
 The following values are accepted:

 | Value     | Description                                          |
 |-----------|------------------------------------------------------|
 | \"audio/*\" | Any audio file type.                                 |
 | \"video/*\" | Any video file type.                                 |
 | \"image/*\" | Any image file type.                                 |
 | mime/type | A complete MIME type, without additional parameters. |
 | .ext      | Indicates any file with the given extension.         |

 The following input types support the `\"accept\"` attribute:

 - `\"file\"`

 > **Note**: the `\"accept\"` attribute is a *hint* to the user agent and does
 > not guarantee that the user will only be able to select files of the specified
 > type.
").
accept(Values) ->
    attribute(~"accept", gleam@string:join(Values, ~",")).

-spec alpha(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Allow a colour's alpha component to be manipulated, allowing the user to
 select a colour with transparency.

 The following input types support the `\"alpha\"` attribute:

 - `\"color\"`
").
alpha(Allowed) ->
    boolean_attribute(~"alpha", Allowed).

-spec autocomplete(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A hint for the user agent to automatically fill the value of the input with
 an appropriate value. The format for the `\"autocomplete\"` attribute is a
 space-separated ordered list of optional tokens:

     \"section-* (shipping | billing) [...fields] webauthn\"

 - `section-*`: used to disambiguate between two fields with otherwise identical
   autocomplete values. The `*` is replaced with a string that identifies the
   section of the form.

 - `shipping | billing`: indicates the field is related to shipping or billing
   address or contact information.

 - `[...fields]`: a space-separated list of field names that are relevant to
   the input, for example `\"email\"`, `\"name family-name\"`, or `\"home tel\"`.

 - `webauthn`: indicates the field can be automatically filled with a WebAuthn
   passkey.

 In addition, the value may instead be `\"off\"` to disable autocomplete for the
 input, or `\"on\"` to let the user agent decide based on context what values
 are appropriate.

 The following input types support the `\"autocomplete\"` attribute:

 - `\"color\"`
 - `\"date\"`
 - `\"datetime-local\"`
 - `\"email\"`
 - `\"hidden\"`
 - `\"month\"`
 - `\"number\"`
 - `\"password\"`
 - `\"range\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"time\"`
 - `\"url\"`
 - `\"week\"`
").
autocomplete(Value) ->
    attribute(~"autocomplete", Value).

-spec checked(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Whether the control is checked or not. When participating in a form, the
 value of the input is included in the form submission if it is checked. For
 checkboxes that do not have a value, the value of the input is `\"on\"` when
 checked.

 The following input types support the `\"checked\"` attribute:

 - `\"checkbox\"`
 - `\"radio\"`
").
checked(Is_checked) ->
    boolean_attribute(~"checked", Is_checked).

-spec default_checked(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Set the default checked state of a form control. This element will appear
 checked to users when the input is first rendered and its value will included in the form
 submission if the user does not change it.

 Just setting a default value and letting the DOM manage the state of an input
 is known as using [_uncontrolled inputs_](https://github.com/lustre-labs/lustre/blob/main/pages/hints/controlled-vs-uncontrolled-inputs.md).
 Doing this means your application cannot set the value of an input after it
 is modified without using an effect.
").
default_checked(Is_checked) ->
    boolean_attribute(~"virtual:defaultChecked", Is_checked).

-spec colorspace(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The color space of the serialised CSS color. It also hints to user agents
 about what kind of interface to present to the user for selecting a color.
 The following values are accepted:

 - `\"limited-srgb\"`: The CSS color is converted to the 'srgb' color space and
   limited to 8-bits per component, e.g., `\"#123456\"` or
   `\"color(srgb 0 1 0 / 0.5)\"`.

 - `\"display-p3\"`: The CSS color is converted to the 'display-p3' color space,
   e.g., `\"color(display-p3 1.84 -0.19 0.72 / 0.6)\"`.

 The following input types support the `\"colorspace\"` attribute:

 - `\"color\"`
").
colorspace(Value) ->
    attribute(~"colorspace", Value).

-spec cols(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A positive integer value indicating how many visible columns the text control
 will have. The default value is 20.").
cols(Value) ->
    attribute(~"cols", erlang:integer_to_binary(Value)).

-spec dirname(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The name of the field included in a form that indicates the directionality of
 the user's input.

 The following input types support the `\"dirname\"` attribute:

 - `\"email\"`
 - `\"hidden\"`
 - `\"password\"`
 - `\"search\"`
 - `\"submit\"
 - `\"tel\"`
 - `\"text\"`
 - `\"url\"`
").
dirname(Direction) ->
    attribute(~"dirname", Direction).

-spec disabled(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Controls whether or not the input is disabled. Disabled inputs are not
 validated during form submission and are not interactive.
").
disabled(Is_disabled) ->
    boolean_attribute(~"disabled", Is_disabled).

-spec for(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
").
for(Id) ->
    attribute(~"for", Id).

-spec form(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Associates the input with a form element located elsewhere in the document.
").
form(Id) ->
    attribute(~"form", Id).

-spec formaction(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The URL to use for form submission. This URL will override the [`\"action\"`](#action)
 attribute on the form element itself, if present.

 The following input types support the `\"formaction\"` attribute:

 - `\"image\"`
 - `\"submit\"`
").
formaction(Url) ->
    attribute(~"formaction", Url).

-spec formenctype(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Entry list encoding type to use for form submission

 - `\"image\"`
 - `\"submit\"`
").
formenctype(Encoding_type) ->
    attribute(~"formenctype", Encoding_type).

-spec formmethod(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Variant to use for form submission

 - `\"image\"`
 - `\"submit\"`
").
formmethod(Method) ->
    attribute(~"formmethod", Method).

-spec formnovalidate(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Bypass form control validation for form submission

 - `\"image\"`
 - `\"submit\"`
").
formnovalidate(No_validate) ->
    boolean_attribute(~"formnovalidate", No_validate).

-spec formtarget(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Navigable for form submission

 - `\"image\"`
 - `\"submit\"`
").
formtarget(Target) ->
    attribute(~"formtarget", Target).

-spec list(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" List of autocomplete options

 The following input types support the `\"list\"` attribute:

 - `\"color\"`
 - `\"date\"`
 - `\"datetime-local\"`
 - `\"email\"`
 - `\"month\"`
 - `\"number\"`
 - `\"range\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"time\"`
 - `\"url\"`
 - `\"week\"`
").
list(Id) ->
    attribute(~"list", Id).

-spec max(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Constrain the maximum value of a form control. The exact syntax of this value
 changes depending on the type of input, for example `\"1\"`, `\"1979-12-31\"`, and
 `\"06:00\"` are all potentially valid values for the `\"max\"` attribute.

 The following input types support the `\"max\"` attribute:

 - `\"date\"`
 - `\"datetime-local\"`
 - `\"month\"`
 - `\"number\"`
 - `\"range\"`
 - `\"time\"`
 - `\"week\"`
").
max(Value) ->
    attribute(~"max", Value).

-spec maxlength(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Maximum length of value

 The following input types support the `\"maxlength\"` attribute:

 - `\"email\"`
 - `\"password\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"url\"`
").
maxlength(Length) ->
    attribute(~"maxlength", erlang:integer_to_binary(Length)).

-spec min(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Minimum value

 The following input types support the `\"min\"` attribute:

 - `\"date\"`
 - `\"datetime-local\"`
 - `\"month\"`
 - `\"number\"`
 - `\"range\"`
 - `\"time\"`
 - `\"week\"`
").
min(Value) ->
    attribute(~"min", Value).

-spec minlength(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Minimum length of value

 - `\"email\"`
 - `\"password\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"url\"`
").
minlength(Length) ->
    attribute(~"minlength", erlang:integer_to_binary(Length)).

-spec multiple(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Whether an input or select may allow multiple values to be selected at once.

 The following input types support the `\"multiple\"` attribute:

 - `\"email\"`
 - `\"file\"`
").
multiple(Allow_multiple) ->
    boolean_attribute(~"multiple", Allow_multiple).

-spec name(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Name of the element to use for form submission and in the form.elements API
").
name(Element_name) ->
    attribute(~"name", Element_name).

-spec pattern(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Pattern to be matched by the form control's value

 - `\"email\"`
 - `\"password\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"url\"`
").
pattern(Regex) ->
    attribute(~"pattern", Regex).

-spec placeholder(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" User-visible label to be placed within the form control

 - `\"email\"`
 - `\"number\"`
 - `\"password\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"url\"`
").
placeholder(Text) ->
    attribute(~"placeholder", Text).

-spec popovertarget(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Targets a popover element to toggle, show, or hide

 The following input types support the `\"popovertarget\"` attribute:

 - `\"button\"`
 - `\"image\"`
 - `\"reset\"`
 - `\"submit\"`
").
popovertarget(Id) ->
    attribute(~"popovertarget", Id).

-spec popovertargetaction(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates whether a targeted popover element is to be toggled, shown, or hidden

 The following input types support the `\"popovertarget\"` attribute:

 - `\"button\"`
 - `\"image\"`
 - `\"reset\"`
 - `\"submit\"`
").
popovertargetaction(Action) ->
    attribute(~"popovertargetaction", Action).

-spec readonly(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Whether to allow the value to be edited by the user

 - `\"date\"`
 - `\"datetime-local\"`
 - `\"email\"`
 - `\"month\"`
 - `\"number\"`
 - `\"password\"`
 - `\"range\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"time\"`
 - `\"url\"`
 - `\"week\"`
").
readonly(Is_readonly) ->
    boolean_attribute(~"readonly", Is_readonly).

-spec required(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Whether the control is required for form submission

 - `\"checkbox\"`
 - `\"date\"`
 - `\"datetime-local\"`
 - `\"email\"`
 - `\"month\"`
 - `\"number\"`
 - `\"password\"`
 - `\"radio\"`
 - `\"range\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"time\"`
 - `\"url\"`
 - `\"week\"`
").
required(Is_required) ->
    boolean_attribute(~"required", Is_required).

-spec rows(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A positive integer value indicating how many visible rows the text control
 will have. The browsers default value is 2.").
rows(Value) ->
    attribute(~"rows", erlang:integer_to_binary(Value)).

-spec selected(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Controls whether or not a select's `<option>` is selected or not. Only one
 option can be selected at a time, unless the [`\"multiple\"`](#multiple)
 attribute is set on the select element.
").
selected(Is_selected) ->
    boolean_attribute(~"selected", Is_selected).

-spec default_selected(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" An `<option>` with this attribute toggled on will be selected when
 its corresponding select is rendered for the first time. Only one
 option can be selected at a time, unless the [`\"multiple\"`](#multiple)
 attribute is set on the select element.

 Just setting a default value and letting the DOM manage the state of an input
 is known as using [_uncontrolled inputs_](https://github.com/lustre-labs/lustre/blob/main/pages/hints/controlled-vs-uncontrolled-inputs.md).
 Doing this means your application cannot set the value of an input after it
 is modified without using an effect.
").
default_selected(Is_selected) ->
    boolean_attribute(~"virtual:defaultSelected", Is_selected).

-spec size(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Size of the control

 The following input types support the `size` attribute:

 - `\"email\"`
 - `\"password\"`
 - `\"search\"`
 - `\"tel\"`
 - `\"text\"`
 - `\"url\"`
").
size(Value) ->
    attribute(~"size", Value).

-spec step(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Granularity to be matched by the form control's value

 The following input types support the `\"step\"` attribute:

 - `\"date\"`
 - `\"datetime-local\"`
 - `\"month\"`
 - `\"number\"`
 - `\"range\"`
 - `\"time\"`
 - `\"week\"`
").
step(Value) ->
    attribute(~"step", Value).

-spec type_(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Type of form control
").
type_(Control_type) ->
    attribute(~"type", Control_type).

-spec value(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the value of an input or form control. Using this attribute will
 make sure the value is always in sync with your application's modelled, a
 practice known as [_controlled inputs_](https://github.com/lustre-labs/lustre/blob/main/pages/hints/controlled-vs-uncontrolled-inputs.md).

 If you'd like to let the DOM manage the value of an input but still set a
 default value for users to see, use the [`default_value`](#default_value)
 attribute instead.
").
value(Control_value) ->
    attribute(~"value", Control_value).

-spec default_value(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Set the default value of an input or form control. This is the value that will
 be shown to users when the input is first rendered and included in the form
 submission if the user does not change it.

 Just setting a default value and letting the DOM manage the state of an input
 is known as using [_uncontrolled inputs_](https://github.com/lustre-labs/lustre/blob/main/pages/hints/controlled-vs-uncontrolled-inputs.md).
 Doing this means your application cannot set the value of an input after it
 is modified without using an effect.
").
default_value(Control_value) ->
    attribute(~"virtual:defaultValue", Control_value).

-spec http_equiv(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Sets a pragma directive for a document. This is used in meta tags to define
 behaviors the user agent should follow.
").
http_equiv(Value) ->
    attribute(~"http-equiv", Value).

-spec content(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the value of the meta element, which varies depending on the value
 of the name or http-equiv attribute.
").
content(Value) ->
    attribute(~"content", Value).

-spec charset(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Declares the character encoding used in the document. When used with a meta
 element, this replaces the need for the `http_equiv(\"content-type\")` attribute.
").
charset(Value) ->
    attribute(~"charset", Value).

-spec media(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the media types the resource applies to. This is commonly used with
 link elements for stylesheets to determine when they should be loaded.
").
media(Query) ->
    attribute(~"media", Query).

-spec autoplay(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates that the media resource should automatically begin playing as soon
 as it can do so without stopping. When not present, the media will not
 automatically play until the user initiates playback.

 > **Note**: Lustre's runtime augments this attribute. Whenever it is toggled
 > to true, the media will begin playing as if the element's `play()` method
 > was called.
").
autoplay(Auto_play) ->
    boolean_attribute(~"autoplay", Auto_play).

-spec controls(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" When present, this attribute shows the browser's built-in control panel for the
 media player, giving users control over playback, volume, seeking, and more.
").
controls(Show_controls) ->
    boolean_attribute(~"controls", Show_controls).

-spec loop(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" When present, this attribute indicates that the media should start over again
 from the beginning when it reaches the end.
").
loop(Should_loop) ->
    boolean_attribute(~"loop", Should_loop).

-spec muted(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" When present, this attribute indicates that the audio output of the media element
 should be initially silenced.
").
muted(Is_muted) ->
    boolean_attribute(~"muted", Is_muted).

-spec playsinline(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Encourages the user agent to display video content within the element's
 playback area rather than in a separate window or fullscreen, especially on
 mobile devices.

 This attribute only acts as a *hint* to the user agent, and setting this to
 false does not imply that the video will be played in fullscreen.
").
playsinline(Play_inline) ->
    boolean_attribute(~"playsinline", Play_inline).

-spec poster(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies an image to be shown while the video is downloading, or until the
 user hits the play button.
").
poster(Url) ->
    attribute(~"poster", Url).

-spec preload(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Provides a hint to the browser about what the author thinks will lead to the
 best user experience. The following values are accepted:

 | Value      | Description                                                      |
 |------------|------------------------------------------------------------------|
 | \"auto\"     | Let's the user agent determine the best option                   |
 | \"metadata\" | Hints to the user agent that it can fetch the metadata only.     |
 | \"none\"     | Hints to the user agent that server traffic should be minimised. |
").
preload(Value) ->
    attribute(~"preload", Value).

-spec shadowrootmode(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the mode for creating a shadow root on a template. Valid values
 include:

 | Value     | Description                                 |
 |-----------|---------------------------------------------|
 | \"open\"    | Shadow root's contents are accessible       |
 | \"closed\"  | Shadow root's contents are not accessible   |

 > **Note**: if you are pre-rendering a Lustre component you must make sure this
 > attribute matches the [`open_shadow_root`](./component.html#open_shadow_root)
 > configuration - or `\"closed\"` if not explicitly set - to ensure the shadow
 > root is created correctly.
").
shadowrootmode(Mode) ->
    attribute(~"shadowrootmode", Mode).

-spec shadowrootdelegatesfocus(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates whether focus should be delegated to the shadow root when an element
 in the shadow tree gains focus.
").
shadowrootdelegatesfocus(Delegates) ->
    boolean_attribute(~"shadowrootdelegatesfocus", Delegates).

-spec shadowrootclonable(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Determines whether the shadow root can be cloned when the host element is
 cloned.
").
shadowrootclonable(Clonable) ->
    boolean_attribute(~"shadowrootclonable", Clonable).

-spec shadowrootserializable(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Controls whether the shadow root should be preserved during serialization
 operations like copying to the clipboard or saving a page.
").
shadowrootserializable(Serializable) ->
    boolean_attribute(~"shadowrootserializable", Serializable).

-spec abbr(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A short, abbreviated description of the header cell's content provided as an
 alternative label to use for the header cell when referencing the cell in other
 contexts. Some user-agents, such as speech readers, may present this description
 before the content itself.
").
abbr(Value) ->
    attribute(~"abbr", Value).

-spec colspan(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A non-negative integer value indicating how many columns the header cell spans
 or extends. The default value is `1`. User agents dismiss values higher than
 `1000` as incorrect, defaulting such values to `1`.
").
colspan(Value) ->
    attribute(~"colspan", erlang:integer_to_binary(Value)).

-spec headers(list(binary())) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A list of space-separated strings corresponding to the id attributes of the
 `<th>` elements that provide the headers for this header cell.
").
headers(Ids) ->
    attribute(~"headers", gleam@string:join(Ids, ~" ")).

-spec rowspan(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A non-negative integer value indicating how many rows the header cell spans
 or extends. The default value is `1`; if its value is set to `0`, the header
 cell will extends to the end of the table grouping section, that the `<th>`
 belongs to. Values higher than `65534` are clipped at `65534`.
").
rowspan(Value) ->
    attribute(~"rowspan", begin
        _pipe = Value,
        _pipe@1 = gleam@int:max(_pipe, 0),
        _pipe@2 = gleam@int:min(_pipe@1, 65534),
        erlang:integer_to_binary(_pipe@2)
    end).

-spec span(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Specifies the number of consecutive columns a `<colgroup>` element spans. The
 value must be a positive integer greater than zero.
").
span(Value) ->
    attribute(~"span", erlang:integer_to_binary(Value)).

-spec scope(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The `scope` attribute specifies whether a header cell is a header for a row,
 column, or group of rows or columns. The following values are accepted:

 The `scope` attribute is only valid on `<th>` elements.
").
scope(Value) ->
    attribute(~"scope", Value).

-spec datetime(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Indicates the time and/or date of a `<time>` element. Values may be one of
 the following formats:

 | Description                       | Syntax                                                                                                                                     | Examples                                                                                                                                   |
 |-----------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------|
 | Valid month string                | `YYYY-MM`                                                                                                                                  | `2011-11`, `2013-05`                                                                                                                       |
 | Valid date string                 | `YYYY-MM-DD`                                                                                                                               | `1887-12-01`                                                                                                                               |
 | Valid local date and time string  | `YYYY-MM-DD HH:MM`, `YYYY-MM-DD HH:MM:SS`, `YYYY-MM-DD HH:MM:SS.mmm`, `YYYY-MM-DDTHH:MM`, `YYYY-MM-DDTHH:MM:SS`, `YYYY-MM-DDTHH:MM:SS.mmm` | `2013-12-25 11:12`, `1972-07-25 13:43:07`, `1941-03-15 07:06:23.678`, `2013-12-25T11:12`, `1972-07-25T13:43:07`, `1941-03-15T07:06:23.678` |
 | Valid global date and time string | A valid local date and time string followed by a valid time-zone offset string                                                             | `2013-12-25 11:12+0200`, `1972-07-25 13:43:07+04:30`, `1941-03-15 07:06:23.678Z`, `2013-12-25T11:12-08:00`                                 |
 | Valid week string                 | `YYYY-WWW`                                                                                                                                 | `2013-W46`                                                                                                                                 |

 A comprehensive list of valid formats can be found on [MDN](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/time#valid_datetime_values).
").
datetime(Value) ->
    attribute(~"datetime", Value).

-spec aria(binary(), binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Add an `aria-*` attribute to an HTML element. The key will be prefixed by
 `aria-`.
").
aria(Name, Value) ->
    attribute(<<"aria-"/utf8, Name/binary>>, Value).

-spec role(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
").
role(Name) ->
    attribute(~"role", Name).

-spec aria_activedescendant(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-activedescendant attribute identifies the currently active element
 when focus is on a composite widget, combobox, textbox, group, or application.
").
aria_activedescendant(Id) ->
    aria(~"activedescendant", Id).

-spec aria_atomic(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" In ARIA live regions, the global aria-atomic attribute indicates whether
 assistive technologies such as a screen reader will present all, or only parts
 of, the changed region based on the change notifications defined by the
 aria-relevant attribute.
").
aria_atomic(Value) ->
    aria(~"atomic", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_autocomplete(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-autocomplete attribute indicates whether inputting text could trigger
 display of one or more predictions of the user's intended value for a combobox,
 searchbox, or textbox and specifies how predictions will be presented if they
 are made.
").
aria_autocomplete(Value) ->
    aria(~"autocomplete", Value).

-spec aria_braillelabel(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-braillelabel property defines a string value that labels the
 current element, which is intended to be converted into Braille.
").
aria_braillelabel(Value) ->
    aria(~"braillelabel", Value).

-spec aria_brailleroledescription(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-brailleroledescription attribute defines a human-readable,
 author-localized abbreviated description for the role of an element intended
 to be converted into Braille.
").
aria_brailleroledescription(Value) ->
    aria(~"brailleroledescription", Value).

-spec aria_busy(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Used in ARIA live regions, the global aria-busy state indicates an element is
 being modified and that assistive technologies may want to wait until the
 changes are complete before informing the user about the update.
").
aria_busy(Value) ->
    aria(~"busy", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_checked(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-checked attribute indicates the current \"checked\" state of checkboxes,
 radio buttons, and other widgets.
").
aria_checked(Value) ->
    aria(~"checked", Value).

-spec aria_colcount(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-colcount attribute defines the total number of columns in a table,
 grid, or treegrid when not all columns are present in the DOM.
").
aria_colcount(Value) ->
    aria(~"colcount", erlang:integer_to_binary(Value)).

-spec aria_colindex(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-colindex attribute defines an element's column index or position with
 respect to the total number of columns within a table, grid, or treegrid.
").
aria_colindex(Value) ->
    aria(~"colindex", erlang:integer_to_binary(Value)).

-spec aria_colindextext(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-colindextext attribute defines a human-readable text alternative of
 the numeric aria-colindex.
").
aria_colindextext(Value) ->
    aria(~"colindextext", Value).

-spec aria_colspan(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-colspan attribute defines the number of columns spanned by a cell
 or gridcell within a table, grid, or treegrid.
").
aria_colspan(Value) ->
    aria(~"colspan", erlang:integer_to_binary(Value)).

-spec aria_controls(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-controls property identifies the element (or elements) whose
 contents or presence are controlled by the element on which this attribute is
 set.
").
aria_controls(Value) ->
    aria(~"controls", Value).

-spec aria_current(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A non-null aria-current state on an element indicates that this element represents
 the current item within a container or set of related elements.
").
aria_current(Value) ->
    aria(~"current", Value).

-spec aria_describedby(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-describedby attribute identifies the element (or elements)
 that describes the element on which the attribute is set.
").
aria_describedby(Value) ->
    aria(~"describedby", Value).

-spec aria_description(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-description attribute defines a string value that describes
 or annotates the current element.
").
aria_description(Value) ->
    aria(~"description", Value).

-spec aria_details(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-details attribute identifies the element (or elements) that
 provide additional information related to the object.
").
aria_details(Value) ->
    aria(~"details", Value).

-spec aria_disabled(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-disabled state indicates that the element is perceivable but disabled,
 so it is not editable or otherwise operable.
").
aria_disabled(Value) ->
    aria(~"disabled", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_errormessage(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-errormessage attribute on an object identifies the element that
 provides an error message for that object.
").
aria_errormessage(Value) ->
    aria(~"errormessage", Value).

-spec aria_expanded(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-expanded attribute is set on an element to indicate if a control is
 expanded or collapsed, and whether or not the controlled elements are displayed
 or hidden.
").
aria_expanded(Value) ->
    aria(~"expanded", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_flowto(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-flowto attribute identifies the next element (or elements) in
 an alternate reading order of content. This allows assistive technology to
 override the general default of reading in document source order at the user's
 discretion.
").
aria_flowto(Value) ->
    aria(~"flowto", Value).

-spec aria_haspopup(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-haspopup attribute indicates the availability and type of interactive
 popup element that can be triggered by the element on which the attribute is
 set.
").
aria_haspopup(Value) ->
    aria(~"haspopup", Value).

-spec aria_hidden(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-hidden state indicates whether the element is exposed to an accessibility
 API.
").
aria_hidden(Value) ->
    aria(~"hidden", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_invalid(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-invalid state indicates the entered value does not conform to the
 format expected by the application.
").
aria_invalid(Value) ->
    aria(~"invalid", Value).

-spec aria_keyshortcuts(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-keyshortcuts attribute indicates keyboard shortcuts that an
 author has implemented to activate or give focus to an element.
").
aria_keyshortcuts(Value) ->
    aria(~"keyshortcuts", Value).

-spec aria_label(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-label attribute defines a string value that can be used to name an
 element, as long as the element's role does not prohibit naming.
").
aria_label(Value) ->
    aria(~"label", Value).

-spec aria_labelledby(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-labelledby attribute identifies the element (or elements) that labels
 the element it is applied to.
").
aria_labelledby(Value) ->
    aria(~"labelledby", Value).

-spec aria_level(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-level attribute defines the hierarchical level of an element within
 a structure.
").
aria_level(Value) ->
    aria(~"level", erlang:integer_to_binary(Value)).

-spec aria_live(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The global aria-live attribute indicates that an element will be updated, and
 describes the types of updates the user agents, assistive technologies, and
 user can expect from the live region.
").
aria_live(Value) ->
    aria(~"live", Value).

-spec aria_modal(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-modal attribute indicates whether an element is modal when displayed.
").
aria_modal(Value) ->
    aria(~"modal", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_multiline(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-multiline attribute indicates whether a textbox accepts multiple
 lines of input or only a single line.
").
aria_multiline(Value) ->
    aria(~"multiline", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_multiselectable(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-multiselectable attribute indicates that the user may select more
 than one item from the current selectable descendants.
").
aria_multiselectable(Value) ->
    aria(~"multiselectable", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_orientation(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-orientation attribute indicates whether the element's orientation is
 horizontal, vertical, or unknown/ambiguous.
").
aria_orientation(Value) ->
    aria(~"orientation", Value).

-spec aria_owns(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-owns attribute identifies an element (or elements) in order to define
 a visual, functional, or contextual relationship between a parent and its
 child elements when the DOM hierarchy cannot be used to represent the relationship.
").
aria_owns(Value) ->
    aria(~"owns", Value).

-spec aria_placeholder(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-placeholder attribute defines a short hint (a word or short phrase)
 intended to help the user with data entry when a form control has no value.
 The hint can be a sample value or a brief description of the expected format.
").
aria_placeholder(Value) ->
    aria(~"placeholder", Value).

-spec aria_posinset(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-posinset attribute defines an element's number or position in the
 current set of listitems or treeitems when not all items are present in the
 DOM.
").
aria_posinset(Value) ->
    aria(~"posinset", erlang:integer_to_binary(Value)).

-spec aria_pressed(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-pressed attribute indicates the current \"pressed\" state of a toggle
 button.
").
aria_pressed(Value) ->
    aria(~"pressed", Value).

-spec aria_readonly(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-readonly attribute indicates that the element is not editable, but is
 otherwise operable.
").
aria_readonly(Value) ->
    aria(~"readonly", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_relevant(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Used in ARIA live regions, the global aria-relevant attribute indicates what
 notifications the user agent will trigger when the accessibility tree within
 a live region is modified.
").
aria_relevant(Value) ->
    aria(~"relevant", Value).

-spec aria_required(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-required attribute indicates that user input is required on the element
 before a form may be submitted.
").
aria_required(Value) ->
    aria(~"required", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_roledescription(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-roledescription attribute defines a human-readable, author-localised
 description for the role of an element.
").
aria_roledescription(Value) ->
    aria(~"roledescription", Value).

-spec aria_rowcount(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-rowcount attribute defines the total number of rows in a table,
 grid, or treegrid.
").
aria_rowcount(Value) ->
    aria(~"rowcount", erlang:integer_to_binary(Value)).

-spec aria_rowindex(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-rowindex attribute defines an element's position with respect to the
 total number of rows within a table, grid, or treegrid.
").
aria_rowindex(Value) ->
    aria(~"rowindex", erlang:integer_to_binary(Value)).

-spec aria_rowindextext(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-rowindextext attribute defines a human-readable text alternative of
 aria-rowindex.
").
aria_rowindextext(Value) ->
    aria(~"rowindextext", Value).

-spec aria_rowspan(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-rowspan attribute defines the number of rows spanned by a cell or
 gridcell within a table, grid, or treegrid.
").
aria_rowspan(Value) ->
    aria(~"rowspan", erlang:integer_to_binary(Value)).

-spec aria_selected(boolean()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-selected attribute indicates the current \"selected\" state of various
 widgets.
").
aria_selected(Value) ->
    aria(~"selected", case Value of
        true ->
            ~"true";

        false ->
            ~"false"
    end).

-spec aria_setsize(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-setsize attribute defines the number of items in the current set of
 listitems or treeitems when not all items in the set are present in the DOM.
").
aria_setsize(Value) ->
    aria(~"setsize", erlang:integer_to_binary(Value)).

-spec aria_sort(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-sort attribute indicates if items in a table or grid are sorted in
 ascending or descending order.
").
aria_sort(Value) ->
    aria(~"sort", Value).

-spec aria_valuemax(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-valuemax attribute defines the maximum allowed value for a range
 widget.
").
aria_valuemax(Value) ->
    aria(~"valuemax", Value).

-spec aria_valuemin(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-valuemin attribute defines the minimum allowed value for a range
 widget.
").
aria_valuemin(Value) ->
    aria(~"valuemin", Value).

-spec aria_valuenow(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-valuenow attribute defines the current value for a range widget.
").
aria_valuenow(Value) ->
    aria(~"valuenow", Value).

-spec aria_valuetext(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" The aria-valuetext attribute defines the human-readable text alternative of
 aria-valuenow for a range widget.
").
aria_valuetext(Value) ->
    aria(~"valuetext", Value).

-spec accumulate(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
accumulate(Value) ->
    attribute(~"accumulate", Value).

-spec additive(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
additive(Value) ->
    attribute(~"additive", Value).

-spec alignment_baseline(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
alignment_baseline(Value) ->
    attribute(~"alignment-baseline", Value).

-spec amplitude(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
amplitude(Value) ->
    attribute(~"amplitude", gleam_stdlib:float_to_string(Value)).

-spec attribute_name(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
attribute_name(Value) ->
    attribute(~"attributeName", Value).

-spec attribute_type(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
attribute_type(Value) ->
    attribute(~"attributeType", Value).

-spec azimuth(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
azimuth(Value) ->
    attribute(~"azimuth", gleam_stdlib:float_to_string(Value)).

-spec base_frequency(float(), float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
base_frequency(Horizontal, Vertical) ->
    Horizontal@1 = gleam@float:max(Horizontal, +0.0),
    Vertical@1 = gleam@float:max(Vertical, +0.0),
    attribute(~"baseFrequency", <<<<(gleam_stdlib:float_to_string(Horizontal@1))/binary, " "/utf8>>/binary, (gleam_stdlib:float_to_string(Vertical@1))/binary>>).

-spec baseline_shift(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
baseline_shift(Value) ->
    attribute(~"baseline-shift", Value).

-spec 'begin'(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
'begin'(Value) ->
    attribute(~"begin", Value).

-spec bias(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
bias(Value) ->
    attribute(~"bias", gleam_stdlib:float_to_string(Value)).

-spec by(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
by(Value) ->
    attribute(~"by", Value).

-spec calc_mode(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
calc_mode(Value) ->
    attribute(~"calcMode", Value).

-spec clip(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
clip(Value) ->
    attribute(~"clip", Value).

-spec clip_path_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
clip_path_units(Value) ->
    attribute(~"clipPathUnits", Value).

-spec clip_path(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
clip_path(Value) ->
    attribute(~"clip-path", Value).

-spec clip_rule(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
clip_rule(Value) ->
    attribute(~"clip-rule", Value).

-spec color(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
color(Value) ->
    attribute(~"color", Value).

-spec color_interpolation(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
color_interpolation(Value) ->
    attribute(~"color-interpolation", Value).

-spec color_interpolation_filters(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
color_interpolation_filters(Value) ->
    attribute(~"color-interpolation-filters", Value).

-spec cursor(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
cursor(Value) ->
    attribute(~"cursor", Value).

-spec cx(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
cx(Value) ->
    attribute(~"cx", Value).

-spec cy(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
cy(Value) ->
    attribute(~"cy", Value).

-spec d(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
d(Value) ->
    attribute(~"d", Value).

-spec diffuse_constant(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
diffuse_constant(Value) ->
    attribute(~"diffuseConstant", gleam_stdlib:float_to_string(Value)).

-spec direction(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
direction(Value) ->
    attribute(~"direction", Value).

-spec display(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
display(Value) ->
    attribute(~"display", Value).

-spec divisor(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
divisor(Value) ->
    attribute(~"divisor", gleam_stdlib:float_to_string(Value)).

-spec dominant_baseline(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
dominant_baseline(Value) ->
    attribute(~"dominant-baseline", Value).

-spec dur(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
dur(Value) ->
    attribute(~"dur", Value).

-spec dx(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
dx(Value) ->
    attribute(~"dx", Value).

-spec dy(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
dy(Value) ->
    attribute(~"dy", Value).

-spec e(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
e(Value) ->
    attribute(~"E", Value).

-spec edge_mode(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
edge_mode(Value) ->
    attribute(~"edgeMode", Value).

-spec elevation(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
elevation(Value) ->
    attribute(~"elevation", gleam_stdlib:float_to_string(Value)).

-spec 'end'(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
'end'(Value) ->
    attribute(~"end", Value).

-spec exponent(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
exponent(Value) ->
    attribute(~"exponent", gleam_stdlib:float_to_string(Value)).

-spec fill(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
fill(Value) ->
    attribute(~"fill", Value).

-spec fill_opacity(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
fill_opacity(Value) ->
    attribute(~"fill-opacity", Value).

-spec fill_rule(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
fill_rule(Value) ->
    attribute(~"fill-rule", Value).

-spec filter(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
filter(Value) ->
    attribute(~"filter", Value).

-spec filter_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
filter_units(Value) ->
    attribute(~"filterUnits", Value).

-spec flood_color(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
flood_color(Value) ->
    attribute(~"flood-color", Value).

-spec flood_opacity(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
flood_opacity(Value) ->
    attribute(~"flood-opacity", Value).

-spec font_family(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
font_family(Value) ->
    attribute(~"font-family", Value).

-spec font_size(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
font_size(Value) ->
    attribute(~"font-size", Value).

-spec font_size_adjust(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
font_size_adjust(Value) ->
    attribute(~"font-size-adjust", Value).

-spec font_stretch(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
font_stretch(Value) ->
    attribute(~"font-stretch", Value).

-spec font_style(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
font_style(Value) ->
    attribute(~"font-style", Value).

-spec font_variant(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
font_variant(Value) ->
    attribute(~"font-variant", Value).

-spec font_weight(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
font_weight(Value) ->
    attribute(~"font-weight", Value).

-spec font_width(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
font_width(Value) ->
    attribute(~"font-width", Value).

-spec fr(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
fr(Value) ->
    attribute(~"fr", Value).

-spec from(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
from(Value) ->
    attribute(~"from", Value).

-spec fx(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
fx(Value) ->
    attribute(~"fx", Value).

-spec fy(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
fy(Value) ->
    attribute(~"fy", Value).

-spec glyph_orientation_horizontal(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
glyph_orientation_horizontal(Value) ->
    attribute(~"glyph-orientation-horizontal", Value).

-spec glyph_orientation_vertical(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
glyph_orientation_vertical(Value) ->
    attribute(~"glyph-orientation-vertical", Value).

-spec gradient_transform(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
gradient_transform(Value) ->
    attribute(~"gradientTransform", Value).

-spec gradient_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
gradient_units(Value) ->
    attribute(~"gradientUnits", Value).

-spec image_rendering(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
image_rendering(Value) ->
    attribute(~"image-rendering", Value).

-spec in_(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
in_(Value) ->
    attribute(~"in", Value).

-spec in2(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
in2(Value) ->
    attribute(~"in2", Value).

-spec intercept(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
intercept(Value) ->
    attribute(~"intercept", Value).

-spec k1(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
k1(Value) ->
    attribute(~"k1", gleam_stdlib:float_to_string(Value)).

-spec k2(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
k2(Value) ->
    attribute(~"k2", gleam_stdlib:float_to_string(Value)).

-spec k3(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
k3(Value) ->
    attribute(~"k3", gleam_stdlib:float_to_string(Value)).

-spec k4(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
k4(Value) ->
    attribute(~"k4", gleam_stdlib:float_to_string(Value)).

-spec kernel_matrix(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
kernel_matrix(Value) ->
    attribute(~"kernelMatrix", Value).

-spec kernel_unit_length(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
kernel_unit_length(Value) ->
    attribute(~"kernelUnitLength", Value).

-spec key_points(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
key_points(Value) ->
    attribute(~"keyPoints", Value).

-spec key_splines(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
key_splines(Value) ->
    attribute(~"keySplines", Value).

-spec key_times(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
key_times(Value) ->
    attribute(~"keyTimes", Value).

-spec length_adjust(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
length_adjust(Value) ->
    attribute(~"lengthAdjust", Value).

-spec letter_spacing(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
letter_spacing(Value) ->
    attribute(~"letter-spacing", Value).

-spec lighting_color(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
lighting_color(Value) ->
    attribute(~"lighting-color", Value).

-spec limiting_cone_angle(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
limiting_cone_angle(Value) ->
    attribute(~"limitingConeAngle", Value).

-spec marker_end(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
marker_end(Value) ->
    attribute(~"marker-end", Value).

-spec marker_mid(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
marker_mid(Value) ->
    attribute(~"marker-mid", Value).

-spec marker_start(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
marker_start(Value) ->
    attribute(~"marker-start", Value).

-spec marker_height(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
marker_height(Value) ->
    attribute(~"markerHeight", Value).

-spec marker_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
marker_units(Value) ->
    attribute(~"markerUnits", Value).

-spec marker_width(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
marker_width(Value) ->
    attribute(~"markerWidth", Value).

-spec mask(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
mask(Value) ->
    attribute(~"mask", Value).

-spec mask_content_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
mask_content_units(Value) ->
    attribute(~"maskContentUnits", Value).

-spec mask_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
mask_units(Value) ->
    attribute(~"maskUnits", Value).

-spec mode(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
mode(Value) ->
    attribute(~"mode", Value).

-spec num_octaves(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
num_octaves(Value) ->
    Value@1 = gleam@int:max(Value, 0),
    attribute(~"numOctaves", erlang:integer_to_binary(Value@1)).

-spec offset(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
offset(Value) ->
    attribute(~"offset", Value).

-spec opacity(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
opacity(Value) ->
    Value@1 = begin
        _pipe = gleam@float:max(Value, +0.0),
        gleam@float:min(_pipe, 1.0)
    end,
    attribute(~"opacity", gleam_stdlib:float_to_string(Value@1)).

-spec operator(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
operator(Value) ->
    attribute(~"operator", Value).

-spec order(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
order(Value) ->
    attribute(~"order", Value).

-spec orient(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
orient(Value) ->
    attribute(~"orient", Value).

-spec origin(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
origin(Value) ->
    attribute(~"origin", Value).

-spec overflow(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
overflow(Value) ->
    attribute(~"overflow", Value).

-spec paint_order(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
paint_order(Value) ->
    attribute(~"paint-order", Value).

-spec path(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
path(Value) ->
    attribute(~"path", Value).

-spec path_length(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
path_length(Value) ->
    attribute(~"pathLength", gleam_stdlib:float_to_string(Value)).

-spec pattern_content_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
pattern_content_units(Value) ->
    attribute(~"patternContentUnits", Value).

-spec pattern_transform(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
pattern_transform(Value) ->
    attribute(~"patternTransform", Value).

-spec pattern_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
pattern_units(Value) ->
    attribute(~"patternUnits", Value).

-spec pointer_events(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
pointer_events(Value) ->
    attribute(~"pointer-events", Value).

-spec points(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
points(Value) ->
    attribute(~"points", Value).

-spec points_at_x(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
points_at_x(Value) ->
    attribute(~"pointsAtX", gleam_stdlib:float_to_string(Value)).

-spec points_at_y(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
points_at_y(Value) ->
    attribute(~"pointsAtY", gleam_stdlib:float_to_string(Value)).

-spec points_at_z(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
points_at_z(Value) ->
    attribute(~"pointsAtZ", gleam_stdlib:float_to_string(Value)).

-spec preserve_alpha(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
preserve_alpha(Value) ->
    attribute(~"preserveAlpha", Value).

-spec preserve_aspect_ratio(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
preserve_aspect_ratio(Value) ->
    attribute(~"preserveAspectRatio", Value).

-spec primitive_units(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
primitive_units(Value) ->
    attribute(~"primitiveUnits", Value).

-spec r(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
r(Value) ->
    attribute(~"r", Value).

-spec radius(float(), float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
radius(Rx, Ry) ->
    attribute(~"radius", <<<<(gleam_stdlib:float_to_string(Rx))/binary, " "/utf8>>/binary, (gleam_stdlib:float_to_string(Ry))/binary>>).

-spec ref_x(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
ref_x(Value) ->
    attribute(~"refX", Value).

-spec ref_y(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
ref_y(Value) ->
    attribute(~"refY", Value).

-spec repeat_count(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
repeat_count(Value) ->
    attribute(~"repeatCount", Value).

-spec repeat_dur(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
repeat_dur(Value) ->
    attribute(~"repeatDur", Value).

-spec required_extensions(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
required_extensions(Value) ->
    attribute(~"requiredExtensions", Value).

-spec required_features(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
required_features(Value) ->
    attribute(~"requiredFeatures", Value).

-spec restart(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
restart(Value) ->
    attribute(~"restart", Value).

-spec result(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
result(Value) ->
    attribute(~"result", Value).

-spec rotate(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
rotate(Value) ->
    attribute(~"rotate", Value).

-spec rx(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
rx(Value) ->
    attribute(~"rx", Value).

-spec ry(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
ry(Value) ->
    attribute(~"ry", Value).

-spec scale(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
scale(Value) ->
    attribute(~"scale", gleam_stdlib:float_to_string(Value)).

-spec seed(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
seed(Value) ->
    attribute(~"seed", gleam_stdlib:float_to_string(Value)).

-spec shape_rendering(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
shape_rendering(Value) ->
    attribute(~"shape-rendering", Value).

-spec side(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
side(Value) ->
    attribute(~"side", Value).

-spec slope(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
slope(Value) ->
    attribute(~"slope", gleam_stdlib:float_to_string(Value)).

-spec spacing(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
spacing(Value) ->
    attribute(~"spacing", Value).

-spec specular_constant(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
specular_constant(Value) ->
    attribute(~"specularConstant", gleam_stdlib:float_to_string(Value)).

-spec specular_exponent(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
specular_exponent(Value) ->
    attribute(~"specularExponent", gleam_stdlib:float_to_string(Value)).

-spec spread_method(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
spread_method(Value) ->
    attribute(~"spreadMethod", Value).

-spec start_offset(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
start_offset(Value) ->
    attribute(~"startOffset", Value).

-spec std_deviation(float(), float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
std_deviation(X, Y) ->
    X@1 = gleam@float:max(X, +0.0),
    Y@1 = gleam@float:max(Y, +0.0),
    attribute(~"stdDeviation", <<<<(gleam_stdlib:float_to_string(X@1))/binary, " "/utf8>>/binary, (gleam_stdlib:float_to_string(Y@1))/binary>>).

-spec stitch_tiles(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stitch_tiles(Value) ->
    attribute(~"stitchTiles", Value).

-spec stop_color(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stop_color(Value) ->
    attribute(~"stop-color", Value).

-spec stop_opacity(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stop_opacity(Value) ->
    Value@1 = begin
        _pipe = gleam@float:max(Value, +0.0),
        gleam@float:min(_pipe, 1.0)
    end,
    attribute(~"stop-opacity", gleam_stdlib:float_to_string(Value@1)).

-spec stroke(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stroke(Value) ->
    attribute(~"stroke", Value).

-spec stroke_dasharray(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stroke_dasharray(Value) ->
    attribute(~"stroke-dasharray", Value).

-spec stroke_dashoffset(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stroke_dashoffset(Value) ->
    attribute(~"stroke-dashoffset", Value).

-spec stroke_linecap(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stroke_linecap(Value) ->
    attribute(~"stroke-linecap", Value).

-spec stroke_linejoin(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stroke_linejoin(Value) ->
    attribute(~"stroke-linejoin", Value).

-spec stroke_miterlimit(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stroke_miterlimit(Value) ->
    Value@1 = gleam@float:max(Value, 1.0),
    attribute(~"stroke-miterlimit", gleam_stdlib:float_to_string(Value@1)).

-spec stroke_opacity(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stroke_opacity(Value) ->
    Value@1 = begin
        _pipe = gleam@float:max(Value, +0.0),
        gleam@float:min(_pipe, 1.0)
    end,
    attribute(~"stroke-opacity", gleam_stdlib:float_to_string(Value@1)).

-spec stroke_width(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
stroke_width(Value) ->
    attribute(~"stroke-width", Value).

-spec surface_scale(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
surface_scale(Value) ->
    attribute(~"surfaceScale", gleam_stdlib:float_to_string(Value)).

-spec system_language(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
system_language(Value) ->
    attribute(~"systemLanguage", Value).

-spec table_values(list(float())) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
table_values(Value) ->
    attribute(~"tableValues", begin
        _pipe = Value,
        _pipe@1 = gleam@list:map(_pipe, fun gleam_stdlib:float_to_string/1),
        gleam@string:join(_pipe@1, ~" ")
    end).

-spec target_x(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
target_x(Value) ->
    attribute(~"targetX", erlang:integer_to_binary(Value)).

-spec target_y(integer()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
target_y(Value) ->
    attribute(~"targetY", erlang:integer_to_binary(Value)).

-spec text_anchor(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
text_anchor(Value) ->
    attribute(~"text-anchor", Value).

-spec text_decoration(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
text_decoration(Value) ->
    attribute(~"text-decoration", Value).

-spec text_overflow(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
text_overflow(Value) ->
    attribute(~"text-overflow", Value).

-spec text_rendering(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
text_rendering(Value) ->
    attribute(~"text-rendering", Value).

-spec text_length(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
text_length(Value) ->
    attribute(~"textLength", Value).

-spec to(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
to(Value) ->
    attribute(~"to", Value).

-spec transform(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
transform(Value) ->
    attribute(~"transform", Value).

-spec transform_origin(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
transform_origin(Value) ->
    attribute(~"transform-origin", Value).

-spec unicode_bidi(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
unicode_bidi(Value) ->
    attribute(~"unicode-bidi", Value).

-spec values(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
values(Value) ->
    attribute(~"values", Value).

-spec vector_effect(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
vector_effect(Value) ->
    attribute(~"vector-effect", Value).

-spec version(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
version(Value) ->
    attribute(~"version", Value).

-spec view_box(float(), float(), float(), float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
view_box(Min_x, Min_y, Width, Height) ->
    attribute(~"viewBox", <<<<<<<<<<<<(gleam_stdlib:float_to_string(Min_x))/binary, " "/utf8>>/binary, (gleam_stdlib:float_to_string(Min_y))/binary>>/binary, " "/utf8>>/binary, (gleam_stdlib:float_to_string(Width))/binary>>/binary, " "/utf8>>/binary, (gleam_stdlib:float_to_string(Height))/binary>>).

-spec visibility(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
visibility(Value) ->
    attribute(~"visibility", Value).

-spec white_space(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
white_space(Value) ->
    attribute(~"white-space", Value).

-spec word_spacing(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
word_spacing(Value) ->
    attribute(~"word-spacing", Value).

-spec writing_mode(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
writing_mode(Value) ->
    attribute(~"writing-mode", Value).

-spec x(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
x(Value) ->
    attribute(~"x", Value).

-spec x1(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
x1(Value) ->
    attribute(~"x1", Value).

-spec x2(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
x2(Value) ->
    attribute(~"x2", Value).

-spec x_channel_selector(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
x_channel_selector(Value) ->
    attribute(~"xChannelSelector", Value).

-spec y(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
y(Value) ->
    attribute(~"y", Value).

-spec y1(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
y1(Value) ->
    attribute(~"y1", Value).

-spec y2(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
y2(Value) ->
    attribute(~"y2", Value).

-spec y_channel_selector(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
y_channel_selector(Value) ->
    attribute(~"yChannelSelector", Value).

-spec z(float()) -> lustre@vdom@vattr:attribute(any()).
-doc(~"
 ").
z(Value) ->
    attribute(~"z", gleam_stdlib:float_to_string(Value)).

