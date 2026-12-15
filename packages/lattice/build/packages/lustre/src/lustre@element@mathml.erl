-module(lustre@element@mathml).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([merror/2, mphantom/2, mprescripts/2, mrow/2, mstyle/2, semantics/2, mmultiscripts/2, mover/2, msub/2, msubsup/2, msup/2, munder/2, munderover/2, mroot/2, msqrt/2, annotation/2, annotation_xml/2, mfrac/2, mn/2, mo/2, mi/2, mpadded/2, ms/2, mspace/1, mtable/2, mtd/2, mtext/2, mtr/2]).

-spec merror(list(lustre@vdom@vattr:attribute(ORX)), list(lustre@vdom@vnode:element(ORX))) -> lustre@vdom@vnode:element(ORX).
merror(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"merror", Attrs, Children).

-spec mphantom(list(lustre@vdom@vattr:attribute(OSD)), list(lustre@vdom@vnode:element(OSD))) -> lustre@vdom@vnode:element(OSD).
mphantom(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mphantom", Attrs, Children).

-spec mprescripts(list(lustre@vdom@vattr:attribute(OSJ)), list(lustre@vdom@vnode:element(OSJ))) -> lustre@vdom@vnode:element(OSJ).
mprescripts(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mprescripts", Attrs, Children).

-spec mrow(list(lustre@vdom@vattr:attribute(OSP)), list(lustre@vdom@vnode:element(OSP))) -> lustre@vdom@vnode:element(OSP).
mrow(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mrow", Attrs, Children).

-spec mstyle(list(lustre@vdom@vattr:attribute(OSV)), list(lustre@vdom@vnode:element(OSV))) -> lustre@vdom@vnode:element(OSV).
mstyle(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mstyle", Attrs, Children).

-spec semantics(list(lustre@vdom@vattr:attribute(OTB)), list(lustre@vdom@vnode:element(OTB))) -> lustre@vdom@vnode:element(OTB).
semantics(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"semantics", Attrs, Children).

-spec mmultiscripts(list(lustre@vdom@vattr:attribute(OTH)), list(lustre@vdom@vnode:element(OTH))) -> lustre@vdom@vnode:element(OTH).
mmultiscripts(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mmultiscripts", Attrs, Children).

-spec mover(list(lustre@vdom@vattr:attribute(OTN)), list(lustre@vdom@vnode:element(OTN))) -> lustre@vdom@vnode:element(OTN).
mover(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mover", Attrs, Children).

-spec msub(list(lustre@vdom@vattr:attribute(OTT)), list(lustre@vdom@vnode:element(OTT))) -> lustre@vdom@vnode:element(OTT).
msub(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"msub", Attrs, Children).

-spec msubsup(list(lustre@vdom@vattr:attribute(OTZ)), list(lustre@vdom@vnode:element(OTZ))) -> lustre@vdom@vnode:element(OTZ).
msubsup(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"msubsup", Attrs, Children).

-spec msup(list(lustre@vdom@vattr:attribute(OUF)), list(lustre@vdom@vnode:element(OUF))) -> lustre@vdom@vnode:element(OUF).
msup(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"msup", Attrs, Children).

-spec munder(list(lustre@vdom@vattr:attribute(OUL)), list(lustre@vdom@vnode:element(OUL))) -> lustre@vdom@vnode:element(OUL).
munder(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"munder", Attrs, Children).

-spec munderover(list(lustre@vdom@vattr:attribute(OUR)), list(lustre@vdom@vnode:element(OUR))) -> lustre@vdom@vnode:element(OUR).
munderover(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"munderover", Attrs, Children).

-spec mroot(list(lustre@vdom@vattr:attribute(OUX)), list(lustre@vdom@vnode:element(OUX))) -> lustre@vdom@vnode:element(OUX).
mroot(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mroot", Attrs, Children).

-spec msqrt(list(lustre@vdom@vattr:attribute(OVD)), list(lustre@vdom@vnode:element(OVD))) -> lustre@vdom@vnode:element(OVD).
msqrt(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"msqrt", Attrs, Children).

-spec annotation(list(lustre@vdom@vattr:attribute(OVJ)), list(lustre@vdom@vnode:element(OVJ))) -> lustre@vdom@vnode:element(OVJ).
annotation(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"annotation", Attrs, Children).

-spec annotation_xml(list(lustre@vdom@vattr:attribute(OVP)), list(lustre@vdom@vnode:element(OVP))) -> lustre@vdom@vnode:element(OVP).
annotation_xml(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"annotation-xml", Attrs, Children).

-spec mfrac(list(lustre@vdom@vattr:attribute(OVV)), list(lustre@vdom@vnode:element(OVV))) -> lustre@vdom@vnode:element(OVV).
mfrac(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mfrac", Attrs, Children).

-spec mn(list(lustre@vdom@vattr:attribute(OWB)), binary()) -> lustre@vdom@vnode:element(OWB).
mn(Attrs, Text) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mn", Attrs, [lustre@element:text(Text)]).

-spec mo(list(lustre@vdom@vattr:attribute(OWF)), binary()) -> lustre@vdom@vnode:element(OWF).
mo(Attrs, Text) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mo", Attrs, [lustre@element:text(Text)]).

-spec mi(list(lustre@vdom@vattr:attribute(OWJ)), binary()) -> lustre@vdom@vnode:element(OWJ).
mi(Attrs, Text) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mi", Attrs, [lustre@element:text(Text)]).

-spec mpadded(list(lustre@vdom@vattr:attribute(OWN)), list(lustre@vdom@vnode:element(OWN))) -> lustre@vdom@vnode:element(OWN).
mpadded(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mpadded", Attrs, Children).

-spec ms(list(lustre@vdom@vattr:attribute(OWT)), binary()) -> lustre@vdom@vnode:element(OWT).
ms(Attrs, Text) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"ms", Attrs, [lustre@element:text(Text)]).

-spec mspace(list(lustre@vdom@vattr:attribute(OWX))) -> lustre@vdom@vnode:element(OWX).
mspace(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mspace", Attrs, []).

-spec mtable(list(lustre@vdom@vattr:attribute(OXB)), list(lustre@vdom@vnode:element(OXB))) -> lustre@vdom@vnode:element(OXB).
mtable(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mtable", Attrs, Children).

-spec mtd(list(lustre@vdom@vattr:attribute(OXH)), list(lustre@vdom@vnode:element(OXH))) -> lustre@vdom@vnode:element(OXH).
mtd(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mtd", Attrs, Children).

-spec mtext(list(lustre@vdom@vattr:attribute(OXN)), binary()) -> lustre@vdom@vnode:element(OXN).
mtext(Attrs, Text) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mtext", Attrs, [lustre@element:text(Text)]).

-spec mtr(list(lustre@vdom@vattr:attribute(OXR)), list(lustre@vdom@vnode:element(OXR))) -> lustre@vdom@vnode:element(OXR).
mtr(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"mtr", Attrs, Children).

