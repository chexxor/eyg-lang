-module(lustre@element@svg).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([animate/1, animate_motion/1, animate_transform/1, mpath/1, set/1, circle/1, ellipse/1, line/1, polygon/1, polyline/1, rect/1, a/2, defs/2, g/2, marker/2, mask/2, missing_glyph/2, pattern/2, svg/2, switch/2, symbol/2, view/2, desc/2, metadata/2, title/2, filter/2, fe_blend/1, fe_color_matrix/1, fe_component_transfer/1, fe_composite/1, fe_convolve_matrix/1, fe_diffuse_lighting/2, fe_displacement_map/1, fe_drop_shadow/1, fe_flood/1, fe_func_a/1, fe_func_b/1, fe_func_g/1, fe_func_r/1, fe_gaussian_blur/1, fe_image/1, fe_merge/2, fe_merge_node/1, fe_morphology/1, fe_offset/1, fe_specular_lighting/2, fe_tile/2, fe_turbulence/1, linear_gradient/2, radial_gradient/2, stop/1, image/1, path/1, text/2, use_/1, fe_distant_light/1, fe_point_light/1, fe_spot_light/1, clip_path/2, script/2, style/2, foreign_object/2, text_path/2, tspan/2]).

-spec animate(list(lustre@vdom@vattr:attribute(OZL))) -> lustre@vdom@vnode:element(OZL).
animate(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"animate", Attrs, []).

-spec animate_motion(list(lustre@vdom@vattr:attribute(OZP))) -> lustre@vdom@vnode:element(OZP).
animate_motion(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"animateMotion", Attrs, []).

-spec animate_transform(list(lustre@vdom@vattr:attribute(OZT))) -> lustre@vdom@vnode:element(OZT).
animate_transform(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"animateTransform", Attrs, []).

-spec mpath(list(lustre@vdom@vattr:attribute(OZX))) -> lustre@vdom@vnode:element(OZX).
mpath(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"mpath", Attrs, []).

-spec set(list(lustre@vdom@vattr:attribute(PAB))) -> lustre@vdom@vnode:element(PAB).
set(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"set", Attrs, []).

-spec circle(list(lustre@vdom@vattr:attribute(PAF))) -> lustre@vdom@vnode:element(PAF).
circle(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"circle", Attrs, []).

-spec ellipse(list(lustre@vdom@vattr:attribute(PAJ))) -> lustre@vdom@vnode:element(PAJ).
ellipse(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"ellipse", Attrs, []).

-spec line(list(lustre@vdom@vattr:attribute(PAN))) -> lustre@vdom@vnode:element(PAN).
line(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"line", Attrs, []).

-spec polygon(list(lustre@vdom@vattr:attribute(PAR))) -> lustre@vdom@vnode:element(PAR).
polygon(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"polygon", Attrs, []).

-spec polyline(list(lustre@vdom@vattr:attribute(PAV))) -> lustre@vdom@vnode:element(PAV).
polyline(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"polyline", Attrs, []).

-spec rect(list(lustre@vdom@vattr:attribute(PAZ))) -> lustre@vdom@vnode:element(PAZ).
rect(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"rect", Attrs, []).

-spec a(list(lustre@vdom@vattr:attribute(PBD)), list(lustre@vdom@vnode:element(PBD))) -> lustre@vdom@vnode:element(PBD).
a(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"a", Attrs, Children).

-spec defs(list(lustre@vdom@vattr:attribute(PBJ)), list(lustre@vdom@vnode:element(PBJ))) -> lustre@vdom@vnode:element(PBJ).
defs(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"defs", Attrs, Children).

-spec g(list(lustre@vdom@vattr:attribute(PBP)), list(lustre@vdom@vnode:element(PBP))) -> lustre@vdom@vnode:element(PBP).
g(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"g", Attrs, Children).

-spec marker(list(lustre@vdom@vattr:attribute(PBV)), list(lustre@vdom@vnode:element(PBV))) -> lustre@vdom@vnode:element(PBV).
marker(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"marker", Attrs, Children).

-spec mask(list(lustre@vdom@vattr:attribute(PCB)), list(lustre@vdom@vnode:element(PCB))) -> lustre@vdom@vnode:element(PCB).
mask(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"mask", Attrs, Children).

-spec missing_glyph(list(lustre@vdom@vattr:attribute(PCH)), list(lustre@vdom@vnode:element(PCH))) -> lustre@vdom@vnode:element(PCH).
missing_glyph(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"missing-glyph", Attrs, Children).

-spec pattern(list(lustre@vdom@vattr:attribute(PCN)), list(lustre@vdom@vnode:element(PCN))) -> lustre@vdom@vnode:element(PCN).
pattern(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"pattern", Attrs, Children).

-spec svg(list(lustre@vdom@vattr:attribute(PCT)), list(lustre@vdom@vnode:element(PCT))) -> lustre@vdom@vnode:element(PCT).
svg(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"svg", Attrs, Children).

-spec switch(list(lustre@vdom@vattr:attribute(PCZ)), list(lustre@vdom@vnode:element(PCZ))) -> lustre@vdom@vnode:element(PCZ).
switch(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"switch", Attrs, Children).

-spec symbol(list(lustre@vdom@vattr:attribute(PDF)), list(lustre@vdom@vnode:element(PDF))) -> lustre@vdom@vnode:element(PDF).
symbol(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"symbol", Attrs, Children).

-spec view(list(lustre@vdom@vattr:attribute(PDL)), list(lustre@vdom@vnode:element(PDL))) -> lustre@vdom@vnode:element(PDL).
view(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"view", Attrs, Children).

-spec desc(list(lustre@vdom@vattr:attribute(PDR)), list(lustre@vdom@vnode:element(PDR))) -> lustre@vdom@vnode:element(PDR).
desc(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"desc", Attrs, Children).

-spec metadata(list(lustre@vdom@vattr:attribute(PDX)), list(lustre@vdom@vnode:element(PDX))) -> lustre@vdom@vnode:element(PDX).
metadata(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"metadata", Attrs, Children).

-spec title(list(lustre@vdom@vattr:attribute(PED)), list(lustre@vdom@vnode:element(PED))) -> lustre@vdom@vnode:element(PED).
title(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"title", Attrs, Children).

-spec filter(list(lustre@vdom@vattr:attribute(PEJ)), list(lustre@vdom@vnode:element(PEJ))) -> lustre@vdom@vnode:element(PEJ).
filter(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"filter", Attrs, Children).

-spec fe_blend(list(lustre@vdom@vattr:attribute(PEP))) -> lustre@vdom@vnode:element(PEP).
fe_blend(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feBlend", Attrs, []).

-spec fe_color_matrix(list(lustre@vdom@vattr:attribute(PET))) -> lustre@vdom@vnode:element(PET).
fe_color_matrix(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feColorMatrix", Attrs, []).

-spec fe_component_transfer(list(lustre@vdom@vattr:attribute(PEX))) -> lustre@vdom@vnode:element(PEX).
fe_component_transfer(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feComponentTransfer", Attrs, []).

-spec fe_composite(list(lustre@vdom@vattr:attribute(PFB))) -> lustre@vdom@vnode:element(PFB).
fe_composite(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feComposite", Attrs, []).

-spec fe_convolve_matrix(list(lustre@vdom@vattr:attribute(PFF))) -> lustre@vdom@vnode:element(PFF).
fe_convolve_matrix(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feConvolveMatrix", Attrs, []).

-spec fe_diffuse_lighting(list(lustre@vdom@vattr:attribute(PFJ)), list(lustre@vdom@vnode:element(PFJ))) -> lustre@vdom@vnode:element(PFJ).
fe_diffuse_lighting(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feDiffuseLighting", Attrs, Children).

-spec fe_displacement_map(list(lustre@vdom@vattr:attribute(PFP))) -> lustre@vdom@vnode:element(PFP).
fe_displacement_map(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feDisplacementMap", Attrs, []).

-spec fe_drop_shadow(list(lustre@vdom@vattr:attribute(PFT))) -> lustre@vdom@vnode:element(PFT).
fe_drop_shadow(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feDropShadow", Attrs, []).

-spec fe_flood(list(lustre@vdom@vattr:attribute(PFX))) -> lustre@vdom@vnode:element(PFX).
fe_flood(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feFlood", Attrs, []).

-spec fe_func_a(list(lustre@vdom@vattr:attribute(PGB))) -> lustre@vdom@vnode:element(PGB).
fe_func_a(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feFuncA", Attrs, []).

-spec fe_func_b(list(lustre@vdom@vattr:attribute(PGF))) -> lustre@vdom@vnode:element(PGF).
fe_func_b(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feFuncB", Attrs, []).

-spec fe_func_g(list(lustre@vdom@vattr:attribute(PGJ))) -> lustre@vdom@vnode:element(PGJ).
fe_func_g(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feFuncG", Attrs, []).

-spec fe_func_r(list(lustre@vdom@vattr:attribute(PGN))) -> lustre@vdom@vnode:element(PGN).
fe_func_r(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feFuncR", Attrs, []).

-spec fe_gaussian_blur(list(lustre@vdom@vattr:attribute(PGR))) -> lustre@vdom@vnode:element(PGR).
fe_gaussian_blur(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feGaussianBlur", Attrs, []).

-spec fe_image(list(lustre@vdom@vattr:attribute(PGV))) -> lustre@vdom@vnode:element(PGV).
fe_image(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feImage", Attrs, []).

-spec fe_merge(list(lustre@vdom@vattr:attribute(PGZ)), list(lustre@vdom@vnode:element(PGZ))) -> lustre@vdom@vnode:element(PGZ).
fe_merge(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feMerge", Attrs, Children).

-spec fe_merge_node(list(lustre@vdom@vattr:attribute(PHF))) -> lustre@vdom@vnode:element(PHF).
fe_merge_node(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feMergeNode", Attrs, []).

-spec fe_morphology(list(lustre@vdom@vattr:attribute(PHJ))) -> lustre@vdom@vnode:element(PHJ).
fe_morphology(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feMorphology", Attrs, []).

-spec fe_offset(list(lustre@vdom@vattr:attribute(PHN))) -> lustre@vdom@vnode:element(PHN).
fe_offset(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feOffset", Attrs, []).

-spec fe_specular_lighting(list(lustre@vdom@vattr:attribute(PHR)), list(lustre@vdom@vnode:element(PHR))) -> lustre@vdom@vnode:element(PHR).
fe_specular_lighting(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feSpecularLighting", Attrs, Children).

-spec fe_tile(list(lustre@vdom@vattr:attribute(PHX)), list(lustre@vdom@vnode:element(PHX))) -> lustre@vdom@vnode:element(PHX).
fe_tile(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feTile", Attrs, Children).

-spec fe_turbulence(list(lustre@vdom@vattr:attribute(PID))) -> lustre@vdom@vnode:element(PID).
fe_turbulence(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feTurbulence", Attrs, []).

-spec linear_gradient(list(lustre@vdom@vattr:attribute(PIH)), list(lustre@vdom@vnode:element(PIH))) -> lustre@vdom@vnode:element(PIH).
linear_gradient(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"linearGradient", Attrs, Children).

-spec radial_gradient(list(lustre@vdom@vattr:attribute(PIN)), list(lustre@vdom@vnode:element(PIN))) -> lustre@vdom@vnode:element(PIN).
radial_gradient(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"radialGradient", Attrs, Children).

-spec stop(list(lustre@vdom@vattr:attribute(PIT))) -> lustre@vdom@vnode:element(PIT).
stop(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"stop", Attrs, []).

-spec image(list(lustre@vdom@vattr:attribute(PIX))) -> lustre@vdom@vnode:element(PIX).
image(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"image", Attrs, []).

-spec path(list(lustre@vdom@vattr:attribute(PJB))) -> lustre@vdom@vnode:element(PJB).
path(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"path", Attrs, []).

-spec text(list(lustre@vdom@vattr:attribute(PJF)), binary()) -> lustre@vdom@vnode:element(PJF).
text(Attrs, Content) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"text", Attrs, [lustre@element:text(Content)]).

-spec use_(list(lustre@vdom@vattr:attribute(PJJ))) -> lustre@vdom@vnode:element(PJJ).
use_(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"use", Attrs, []).

-spec fe_distant_light(list(lustre@vdom@vattr:attribute(PJN))) -> lustre@vdom@vnode:element(PJN).
fe_distant_light(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feDistantLight", Attrs, []).

-spec fe_point_light(list(lustre@vdom@vattr:attribute(PJR))) -> lustre@vdom@vnode:element(PJR).
fe_point_light(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"fePointLight", Attrs, []).

-spec fe_spot_light(list(lustre@vdom@vattr:attribute(PJV))) -> lustre@vdom@vnode:element(PJV).
fe_spot_light(Attrs) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"feSpotLight", Attrs, []).

-spec clip_path(list(lustre@vdom@vattr:attribute(PJZ)), list(lustre@vdom@vnode:element(PJZ))) -> lustre@vdom@vnode:element(PJZ).
clip_path(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"clipPath", Attrs, Children).

-spec script(list(lustre@vdom@vattr:attribute(PKF)), binary()) -> lustre@vdom@vnode:element(PKF).
script(Attrs, Js) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"script", Attrs, [lustre@element:text(Js)]).

-spec style(list(lustre@vdom@vattr:attribute(PKJ)), binary()) -> lustre@vdom@vnode:element(PKJ).
style(Attrs, Css) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"style", Attrs, [lustre@element:text(Css)]).

-spec foreign_object(list(lustre@vdom@vattr:attribute(PKN)), list(lustre@vdom@vnode:element(PKN))) -> lustre@vdom@vnode:element(PKN).
foreign_object(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"foreignObject", Attrs, Children).

-spec text_path(list(lustre@vdom@vattr:attribute(PKT)), list(lustre@vdom@vnode:element(PKT))) -> lustre@vdom@vnode:element(PKT).
text_path(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"textPath", Attrs, Children).

-spec tspan(list(lustre@vdom@vattr:attribute(PKZ)), list(lustre@vdom@vnode:element(PKZ))) -> lustre@vdom@vnode:element(PKZ).
tspan(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"tspan", Attrs, Children).

