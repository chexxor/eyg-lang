-module(lustre@element@html).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([html/2, text/1, base/1, head/2, link/1, meta/1, style/2, title/2, body/2, address/2, article/2, aside/2, footer/2, header/2, h1/2, h2/2, h3/2, h4/2, h5/2, h6/2, hgroup/2, main/2, nav/2, section/2, search/2, blockquote/2, dd/2, 'div'/2, dl/2, dt/2, figcaption/2, figure/2, hr/1, li/2, menu/2, ol/2, p/2, pre/2, ul/2, a/2, abbr/2, b/2, bdi/2, bdo/2, br/1, cite/2, code/2, data/2, dfn/2, em/2, i/2, kbd/2, mark/2, q/2, rp/2, rt/2, ruby/2, s/2, samp/2, small/2, span/2, strong/2, sub/2, sup/2, time/2, u/2, var/2, wbr/1, area/1, audio/2, img/1, map/2, track/1, video/2, embed/1, iframe/1, object/1, picture/2, portal/1, source/1, math/2, svg/2, canvas/1, noscript/2, script/2, del/2, ins/2, caption/2, col/1, colgroup/2, table/2, tbody/2, td/2, tfoot/2, th/2, thead/2, tr/2, button/2, datalist/2, fieldset/2, form/2, input/1, label/2, legend/2, meter/2, optgroup/2, option/2, output/2, progress/2, select/2, textarea/2, details/2, dialog/2, summary/2, slot/2, template/2]).

-spec html(list(lustre@vdom@vattr:attribute(IBZ)), list(lustre@vdom@vnode:element(IBZ))) -> lustre@vdom@vnode:element(IBZ).
-doc(~" The `<html>` element is the root of an HTML document. When server rendering
 a page with Lustre, it's important to always start with the `<html>` element
 and its two child elements: [`<head>`](#head) and [`<body>`](#body).
 
 Common attributes include: [`lang`](../attributes.html#lang).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/html
 ").
html(Attrs, Children) ->
    lustre@element:element(~"html", Attrs, Children).

-spec text(binary()) -> lustre@vdom@vnode:element(any()).
-doc(~" Renders a plain text node. For example, to produce the following HTML...
 
 ```html
 <h1>
   Hello, Lucy!
 </h1>
 ```
 
 ... you would write:
 
 ```gleam
 html.h1([], [
   html.text(\"Hello, Lucy!\"),
 ])
 ```
 ").
text(Content) ->
    lustre@element:text(Content).

-spec base(list(lustre@vdom@vattr:attribute(ICH))) -> lustre@vdom@vnode:element(ICH).
-doc(~" The `<base>` element lets you change the base URL for all relative URLs in
 the document. 
 
 Common attributes include: [`href`](../attributes.html#href) and
 [`target`](../attributes.html#target).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/base
 ").
base(Attrs) ->
    lustre@element:element(~"base", Attrs, []).

-spec head(list(lustre@vdom@vattr:attribute(ICL)), list(lustre@vdom@vnode:element(ICL))) -> lustre@vdom@vnode:element(ICL).
-doc(~" The `<head>` element contains metadata and links to other resources like
 scripts and stylesheets. The content of the `<head>` element is not displayed
 to the user but is instead is provided for machine processing.
 
 When server rendering a page with Lustre, it's important to always start with
 the [`<html>`](#html) element and its two child elements: `<head>`] and
 [`<body>`](#body).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/head
 ").
head(Attrs, Children) ->
    lustre@element:element(~"head", Attrs, Children).

-spec link(list(lustre@vdom@vattr:attribute(ICR))) -> lustre@vdom@vnode:element(ICR).
-doc(~" You can use the `<link>` element to include external resources like stylesheets,
 fonts, and icons for mobile devices.
 
 Common attributes include: [`as_`](../attributes.html#as_),
 [`blocking`](../attributes.html#blocking),
 [`crossorigin`](../attributes.html#crossorigin),
 [`disabled`](../attributes.html#disabled),
 [`fetchpriority`](../attributes.html#fetchpriority),
 [`href`](../attributes.html#href),
 [`hreflang`](../attributes.html#hreflang),
 [`imagesizes`](../attributes.html#imagesizes),
 [`imagesrcset`](../attributes.html#imagesrcset),
 [`integrity`](../attributes.html#integrity),
 [`media`](../attributes.html#media),
 [`referrerpolicy`](../attributes.html#referrerpolicy),
 [`rel`](../attributes.html#rel),
 [`sizes`](../attributes.html#sizes),
 [`title`](../attributes.html#title),
 [`type_`](../attributes.html#type_).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/link
 ").
link(Attrs) ->
    lustre@element:element(~"link", Attrs, []).

-spec meta(list(lustre@vdom@vattr:attribute(ICV))) -> lustre@vdom@vnode:element(ICV).
-doc(~" The `<meta>` element is used to provide arbitrary metadata about the document
 that cannot be represented by existing more-specific elements. The kind of
 metadata being provided depends on which one of the follow attributes is used:
 
 - [`name`](../attributes.html#name) means the element is providing metadata
   about the entire page, such as the author, its description, or some keywords.
 
 - [`http_equiv`](../attributes.html#http_equiv) is used to simulate certain
   HTTP headers as if the response that returned the HTML document included them.
 
 - The [`charset`](../attributes.html#charset) attribute specifies the character
   encoding for the HTML document.
 
 - [`itemprop`](../attributes.html#itemprop) is used to specify machine-readable
   microdata that may be used by search engines and crawlers to better-understand
   the content.
 
 Common attributes include: [`charset`](../attributes.html#charset),
 [`content`](../attributes.html#content),
 [`http_equiv`](../attributes.html#http_equiv),
 [`media`](../attributes.html#media),
 [`name`](../attributes.html#name),
 [`itemprop`](../attributes.html#itemprop).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/meta
 ").
meta(Attrs) ->
    lustre@element:element(~"meta", Attrs, []).

-spec style(list(lustre@vdom@vattr:attribute(ICZ)), binary()) -> lustre@vdom@vnode:element(ICZ).
-doc(~" The `<style>` element is used to embed CSS styles on the page without linking
 to an external stylesheet. Style elements are most commonly placed in the
 [`<head>`](#head) of the document, but can also appear elsewhere in the
 [`<body>`](#body) when making use of the [`@scope`](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@scope)
 rule.
 
 Common attributes include: [`blocking`](../attributes.html#blocking),
 [`media`](../attributes.html#media),
 [`nonce`](../attributes.html#nonce),
 [`title`](../attributes.html#title).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/style
 ").
style(Attrs, Css) ->
    lustre@element:unsafe_raw_html(~"", ~"style", Attrs, Css).

-spec title(list(lustre@vdom@vattr:attribute(IDD)), binary()) -> lustre@vdom@vnode:element(IDD).
-doc(~" The `<title>` element should appear in the [`<head>`](#head) of every HTML
 document. It is displayed in the browser's title bar, used by search engines,
 and announced by accessibility tools.
 
 The content of the `<title>` element should be plain text and any HTML tags
 will be ignored.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/title
 ").
title(Attrs, Content) ->
    lustre@element:element(~"title", Attrs, [text(Content)]).

-spec body(list(lustre@vdom@vattr:attribute(IDH)), list(lustre@vdom@vnode:element(IDH))) -> lustre@vdom@vnode:element(IDH).
-doc(~" The `<body>` element contains the human-readable content of an HTML document.
 It is always a direct child of the [`<html>`](#html) element and should be
 accompanied by a single [`<head>`](#head) element.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/body
 ").
body(Attrs, Children) ->
    lustre@element:element(~"body", Attrs, Children).

-spec address(list(lustre@vdom@vattr:attribute(IDN)), list(lustre@vdom@vnode:element(IDN))) -> lustre@vdom@vnode:element(IDN).
-doc(~" One of many semantic HTML elements that make your content more-accessible
 and easier to understand for search engines and other automations. The
 `<address>` element contains _contact information_ for a person, group, or
 organisation. This _may_ be a physical address, but it may also be an email
 address, phone number, URL, social media handle, or any other form of contact
 information.
 
 Semantically, the `<address>` element provides contact information for its
 _furthest_ [`<article>`](#article) or [`<body>`](#body) ancestor, and should
 not be used to provide general contact information unrelated to those elements.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/address
 ").
address(Attrs, Children) ->
    lustre@element:element(~"address", Attrs, Children).

-spec article(list(lustre@vdom@vattr:attribute(IDT)), list(lustre@vdom@vnode:element(IDT))) -> lustre@vdom@vnode:element(IDT).
-doc(~" An `<article>` represents self-contained content that could be independently
 understood or distributed without the context of the rest of the document.
 Although the name of the element implies long-form content, its suitable for
 a wide range of content such as forum posts, product cards, and other small
 widgets.
 
 Articles may be nested. For example a weather card could be an `<article>`
 containing multiple nested `<article>` elements for each daily forecast.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/article
 ").
article(Attrs, Children) ->
    lustre@element:element(~"article", Attrs, Children).

-spec aside(list(lustre@vdom@vattr:attribute(IDZ)), list(lustre@vdom@vnode:element(IDZ))) -> lustre@vdom@vnode:element(IDZ).
-doc(~" The `<aside>` element represents content that is tangentially related to the
 main content of the document, such as sidebars, pull quotes, or ads.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/aside
 ").
aside(Attrs, Children) ->
    lustre@element:element(~"aside", Attrs, Children).

-spec footer(list(lustre@vdom@vattr:attribute(IEF)), list(lustre@vdom@vnode:element(IEF))) -> lustre@vdom@vnode:element(IEF).
-doc(~" The `<footer>` element can be used to include author information, copyright
 notices, links to related documents, and other information about the containing
 document or sectioning element (such as an [`<article>`](#article) or
 [`<section>`](#section)).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/footer
 ").
footer(Attrs, Children) ->
    lustre@element:element(~"footer", Attrs, Children).

-spec header(list(lustre@vdom@vattr:attribute(IEL)), list(lustre@vdom@vnode:element(IEL))) -> lustre@vdom@vnode:element(IEL).
-doc(~" When not nested within a sectioning element such as [`<main>`](#main) or
 [`<article>`](#article), the `<header>` element represents a site-wide banner
 typically containing the site logo, search features, and global navigation.
 
 When nested within a sectioning element, the `<header>` element becomes a
 container for introductory content or navigational aids related specifically
 to that section.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/header
 ").
header(Attrs, Children) ->
    lustre@element:element(~"header", Attrs, Children).

-spec h1(list(lustre@vdom@vattr:attribute(IER)), list(lustre@vdom@vnode:element(IER))) -> lustre@vdom@vnode:element(IER).
-doc(~" The heading elements `<h1>` through [`<h6>`](#h6) represent the six levels
 of section headings in a document. Headings are a _crucial_ navigation aid
 for screen readers and as such it is important that headings correctly form
 a hierarchical structure without skipping levels.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 ").
h1(Attrs, Children) ->
    lustre@element:element(~"h1", Attrs, Children).

-spec h2(list(lustre@vdom@vattr:attribute(IEX)), list(lustre@vdom@vnode:element(IEX))) -> lustre@vdom@vnode:element(IEX).
-doc(~" The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 of section headings in a document. Headings are a _crucial_ navigation aid
 for screen readers and as such it is important that headings correctly form
 a hierarchical structure without skipping levels.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 ").
h2(Attrs, Children) ->
    lustre@element:element(~"h2", Attrs, Children).

-spec h3(list(lustre@vdom@vattr:attribute(IFD)), list(lustre@vdom@vnode:element(IFD))) -> lustre@vdom@vnode:element(IFD).
-doc(~" The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 of section headings in a document. Headings are a _crucial_ navigation aid
 for screen readers and as such it is important that headings correctly form
 a hierarchical structure without skipping levels.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 ").
h3(Attrs, Children) ->
    lustre@element:element(~"h3", Attrs, Children).

-spec h4(list(lustre@vdom@vattr:attribute(IFJ)), list(lustre@vdom@vnode:element(IFJ))) -> lustre@vdom@vnode:element(IFJ).
-doc(~" The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 of section headings in a document. Headings are a _crucial_ navigation aid
 for screen readers and as such it is important that headings correctly form
 a hierarchical structure without skipping levels.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 ").
h4(Attrs, Children) ->
    lustre@element:element(~"h4", Attrs, Children).

-spec h5(list(lustre@vdom@vattr:attribute(IFP)), list(lustre@vdom@vnode:element(IFP))) -> lustre@vdom@vnode:element(IFP).
-doc(~" The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 of section headings in a document. Headings are a _crucial_ navigation aid
 for screen readers and as such it is important that headings correctly form
 a hierarchical structure without skipping levels.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 ").
h5(Attrs, Children) ->
    lustre@element:element(~"h5", Attrs, Children).

-spec h6(list(lustre@vdom@vattr:attribute(IFV)), list(lustre@vdom@vnode:element(IFV))) -> lustre@vdom@vnode:element(IFV).
-doc(~" The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 of section headings in a document. Headings are a _crucial_ navigation aid
 for screen readers and as such it is important that headings correctly form
 a hierarchical structure without skipping levels.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 ").
h6(Attrs, Children) ->
    lustre@element:element(~"h6", Attrs, Children).

-spec hgroup(list(lustre@vdom@vattr:attribute(IGB)), list(lustre@vdom@vnode:element(IGB))) -> lustre@vdom@vnode:element(IGB).
-doc(~" The `<hgroup`> element can be used to group a single heading element with
 one or more [paragraphs](#p) acting as subheadings, alternative titles, or
 taglines.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/hgroup
 ").
hgroup(Attrs, Children) ->
    lustre@element:element(~"hgroup", Attrs, Children).

-spec main(list(lustre@vdom@vattr:attribute(IGH)), list(lustre@vdom@vnode:element(IGH))) -> lustre@vdom@vnode:element(IGH).
-doc(~" The `<main>` element contains the main content of the page. It should be 
 content unique to that page and not include shared or repeated elements
 like sidebars or navigation menus.
 
 There should only be one visible `<main>` element on the page.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/main
 ").
main(Attrs, Children) ->
    lustre@element:element(~"main", Attrs, Children).

-spec nav(list(lustre@vdom@vattr:attribute(IGN)), list(lustre@vdom@vnode:element(IGN))) -> lustre@vdom@vnode:element(IGN).
-doc(~" The `<nav>` element represents content whose primary purpose is to provide
 links to content either on the page or elsewhere. Using the `<nav>` element
 where appropriate can help screen readers and other user agents better-present
 the page by, for example, omitting navigational content from the main reading
 flow.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/nav
 ").
nav(Attrs, Children) ->
    lustre@element:element(~"nav", Attrs, Children).

-spec section(list(lustre@vdom@vattr:attribute(IGT)), list(lustre@vdom@vnode:element(IGT))) -> lustre@vdom@vnode:element(IGT).
-doc(~" A `<section>` is the most general sectioning element. It represents a standalone
 section of content without any additional semantics. Because of that, it's
 important that each `<section>` _always_ has a heading to identify its content.
 
 Before using a `<section>`, consider whether a more-specific element can be
 used such as [`<article>`](#article), [`<aside>`](#aside), [`<main>`](#main),
 or [`<nav>`](#nav).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/section
 ").
section(Attrs, Children) ->
    lustre@element:element(~"section", Attrs, Children).

-spec search(list(lustre@vdom@vattr:attribute(IGZ)), list(lustre@vdom@vnode:element(IGZ))) -> lustre@vdom@vnode:element(IGZ).
-doc(~" The `<search>` sectioning element identifies its content as a collection of
 controls or other content specifically related to search or filtering
 functionality.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/search
 ").
search(Attrs, Children) ->
    lustre@element:element(~"search", Attrs, Children).

-spec blockquote(list(lustre@vdom@vattr:attribute(IHF)), list(lustre@vdom@vnode:element(IHF))) -> lustre@vdom@vnode:element(IHF).
-doc(~" Use the `<blockquote>` element to render an extended or visually distinct
 quotation.
 
 Common attributes include: [`cite`](../attribute.html#cite)
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/blockquote
 ").
blockquote(Attrs, Children) ->
    lustre@element:element(~"blockquote", Attrs, Children).

-spec dd(list(lustre@vdom@vattr:attribute(IHL)), list(lustre@vdom@vnode:element(IHL))) -> lustre@vdom@vnode:element(IHL).
-doc(~" The `<dd>` element provides a description or definition for a preceding
 [term](#dt) in a [description list](#dl).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/dd
 ").
dd(Attrs, Children) ->
    lustre@element:element(~"dd", Attrs, Children).

-spec 'div'(list(lustre@vdom@vattr:attribute(IHR)), list(lustre@vdom@vnode:element(IHR))) -> lustre@vdom@vnode:element(IHR).
-doc(~" A `<div>` is a generic container with no special meaning or semantics. These
 elements are primarily used for grouping and styling content with CSS.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/div
 ").
'div'(Attrs, Children) ->
    lustre@element:element(~"div", Attrs, Children).

-spec dl(list(lustre@vdom@vattr:attribute(IHX)), list(lustre@vdom@vnode:element(IHX))) -> lustre@vdom@vnode:element(IHX).
dl(Attrs, Children) ->
    lustre@element:element(~"dl", Attrs, Children).

-spec dt(list(lustre@vdom@vattr:attribute(IID)), list(lustre@vdom@vnode:element(IID))) -> lustre@vdom@vnode:element(IID).
-doc(~" The `<dt>` element represents a term in a [description list](#dl) that will
 be defined by a subsequent [`<dd>`](#dd) element.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/dt
 ").
dt(Attrs, Children) ->
    lustre@element:element(~"dt", Attrs, Children).

-spec figcaption(list(lustre@vdom@vattr:attribute(IIJ)), list(lustre@vdom@vnode:element(IIJ))) -> lustre@vdom@vnode:element(IIJ).
-doc(~" The `<figcaption>` element is used inside a [`<figure>`](#figure) to provide
 a caption or legend for the figure. It is also used by assistive technologies
 to provide a description of the figure and is therefore important to include
 when content such as a chart would otherwise lack a textual description.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/figcaption
 ").
figcaption(Attrs, Children) ->
    lustre@element:element(~"figcaption", Attrs, Children).

-spec figure(list(lustre@vdom@vattr:attribute(IIP)), list(lustre@vdom@vnode:element(IIP))) -> lustre@vdom@vnode:element(IIP).
-doc(~" The `<figure>` element is used to represent self-contained content such as
 an image or code snippet that is referenced in the main content but could be
 understood independently too.
 
 For figures containing charts, code snippets, quotes, or other content that
 may not have an inherent textual description, it is important to include a
 [`<figcaption>`](#figcaption) element to provide a description for assistive
 technologies.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/figure
 ").
figure(Attrs, Children) ->
    lustre@element:element(~"figure", Attrs, Children).

-spec hr(list(lustre@vdom@vattr:attribute(IIV))) -> lustre@vdom@vnode:element(IIV).
-doc(~" The `<hr>` element marks a thematic break between two elements. It should not
 be used as a generic divider between elements or controls.
 
 Additionally, the `<hr>` element may be used inside a [`<select>`](#select)
 to separate groups of options within the dropdown menu.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/hr
 ").
hr(Attrs) ->
    lustre@element:element(~"hr", Attrs, []).

-spec li(list(lustre@vdom@vattr:attribute(IIZ)), list(lustre@vdom@vnode:element(IIZ))) -> lustre@vdom@vnode:element(IIZ).
-doc(~" The `<li>` element represents one item in an [ordered](#ol) list, an [unordered](#ul)
 list, or a [`<menu>`](#menu). The `<li>` element must be a _direct_ child of
 one of these elements in order to be valid HTML.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/li
 ").
li(Attrs, Children) ->
    lustre@element:element(~"li", Attrs, Children).

-spec menu(list(lustre@vdom@vattr:attribute(IJF)), list(lustre@vdom@vnode:element(IJF))) -> lustre@vdom@vnode:element(IJF).
-doc(~" The `<menu>` element is equivalent to the [`<ul>`](#ul) element and represents
 an unordered list of items. You might prefer to use this in your markup to
 contain a list of commands or controls rather than a bulleted list used in
 prose.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/menu
 ").
menu(Attrs, Children) ->
    lustre@element:element(~"menu", Attrs, Children).

-spec ol(list(lustre@vdom@vattr:attribute(IJL)), list(lustre@vdom@vnode:element(IJL))) -> lustre@vdom@vnode:element(IJL).
-doc(~" The `<ol>` element represents an _ordered_ list of content such that rearranging
 the items would change or destroy the meaning of the list.
 
 Common attributes include: [`reversed`](../attribute.html#reversed),
 [`start`](../attribute.html#start), and [`type`](../attribute.html#type).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/ol
 ").
ol(Attrs, Children) ->
    lustre@element:element(~"ol", Attrs, Children).

-spec p(list(lustre@vdom@vattr:attribute(IJR)), list(lustre@vdom@vnode:element(IJR))) -> lustre@vdom@vnode:element(IJR).
-doc(~" The `<p>` element represents a paragraph of text. Breaking your content up
 into separate paragraphs improves readability for sighted users, but also
 improves the experience for users of assistive technologies too as it makes
 it possible to quickly skim through the content.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/p
 ").
p(Attrs, Children) ->
    lustre@element:element(~"p", Attrs, Children).

-spec pre(list(lustre@vdom@vattr:attribute(IJX)), list(lustre@vdom@vnode:element(IJX))) -> lustre@vdom@vnode:element(IJX).
-doc(~" You can use the `<pre>` element to display text exactly as it is provided,
 without any additional formatting or interpretation. The `<pre>` element is
 commonly used as a container for semantic elements such as [`<code>`] or
 [`<samp>`](#samp).
 
 Because the formatting of `<pre>` text is typically an important part of its
 meaning, you should think about how users of screen readers and other assistive
 technologies will understand your content. One common approach is to wrap
 the `<pre>` element in a [`<figure>`](#figure) element and then provide a
 descriptive [`<figcaption>`](#figcaption) that can be read by assistive
 technologies.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/pre
 ").
pre(Attrs, Children) ->
    lustre@element:element(~"pre", Attrs, Children).

-spec ul(list(lustre@vdom@vattr:attribute(IKD)), list(lustre@vdom@vnode:element(IKD))) -> lustre@vdom@vnode:element(IKD).
-doc(~" The `<ul>` element represents an _unordered_ list of content such that the
 order of the items does not carry any special meaning. It is equivalent to
 the [`<menu>`](#menu) element but may be preferable in prose and other content
 where a bulleted list makes more sense than a menu of options.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/ul
 ").
ul(Attrs, Children) ->
    lustre@element:element(~"ul", Attrs, Children).

-spec a(list(lustre@vdom@vattr:attribute(IKJ)), list(lustre@vdom@vnode:element(IKJ))) -> lustre@vdom@vnode:element(IKJ).
-doc(~" When paired with the [`href`](../attribute.html#href) attribute, the `<a>`
 element creates a hyperlink to another page, file, or email address.
 
 The content inside an `<a>` element should accurately describe where the link
 goes, without relying on any surrounding text or context. For example, a
 common _misuse_ is using link text link \"here\" or \"read more.\" For screen readers
 or users navigating using the keyboard, just having this text announced provides
 no indication of where the link will take them. 
 
 Common attributes include: [`download`](../attribute.html#download),
 [`href`](../attribute.html#href), [`hreflang`](../attribute.html#hreflang),
 [`ping`](../attribute.html#ping), [`referrerpolicy`](../attribute.html#referrerpolicy),
 [`rel`](../attribute.html#rel), [`target`](../attribute.html#target), and 
 [`type`](../attribute.html#type).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/a
 ").
a(Attrs, Children) ->
    lustre@element:element(~"a", Attrs, Children).

-spec abbr(list(lustre@vdom@vattr:attribute(IKP)), list(lustre@vdom@vnode:element(IKP))) -> lustre@vdom@vnode:element(IKP).
-doc(~" The `<abbr>` element makes it possible to provide an abbreviation or acronym
 for a term in an accessible way. When paired with the [`title`](../attribute.html#title),
 you can provide the full description of the term that users can reveal by 
 hovering over the element or be announced by assistive technologies.
 
 Common attributes include: [`title`](../attribute.html#title).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/abbr
 ").
abbr(Attrs, Children) ->
    lustre@element:element(~"abbr", Attrs, Children).

-spec b(list(lustre@vdom@vattr:attribute(IKV)), list(lustre@vdom@vnode:element(IKV))) -> lustre@vdom@vnode:element(IKV).
-doc(~" The `<b>` element represents text that should draw the users attention without
 implying any added importance or emphasis. It is commonly used to highlight
 keywords or product names. 
 
 The `<b>` element is one of many elements that can be used to attach additional
 semantics to a piece of text:
 
 - `<cite>` for citing a reference or source.
 - `<em>` for adding emphasis.
 - `<i>` to indicate a different voice or mood.
 - `<mark>` for highlighting text.
 - `<strong>` to indicate greater importance.
 - `<u>` for non-textual annotations.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/b
 ").
b(Attrs, Children) ->
    lustre@element:element(~"b", Attrs, Children).

-spec bdi(list(lustre@vdom@vattr:attribute(ILB)), list(lustre@vdom@vnode:element(ILB))) -> lustre@vdom@vnode:element(ILB).
-doc(~" You can use the `<bdi>` element to embed text that may have a different text
 directionality than the surrounding content, such as embedding an Arabic
 quotation within a paragraph of English text.
 
 Common attributes include: [`dir`](../attribute.html#dir).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/bdi
 ").
bdi(Attrs, Children) ->
    lustre@element:element(~"bdi", Attrs, Children).

-spec bdo(list(lustre@vdom@vattr:attribute(ILH)), list(lustre@vdom@vnode:element(ILH))) -> lustre@vdom@vnode:element(ILH).
-doc(~" The `<bdo>` element allows you to override the content's directionality of
 text, for example to write a paragraph of English text in reverse. 
 
 Common attributes include: [`dir`](../attribute.html#dir).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/bdo
 ").
bdo(Attrs, Children) ->
    lustre@element:element(~"bdo", Attrs, Children).

-spec br(list(lustre@vdom@vattr:attribute(ILN))) -> lustre@vdom@vnode:element(ILN).
-doc(~" The `<br>` element is used to insert a line break in a paragraph or block of
 text for stylistic purposes. 
 
 It is important *not* to use the `<br>` element to (visually) create separate
 paragraphs of text as this greatly harms accessibility. You should only use
 the `<br>` element where it is stylistically appropriate, such as in a poem
 or when writing out an address.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/br
 ").
br(Attrs) ->
    lustre@element:element(~"br", Attrs, []).

-spec cite(list(lustre@vdom@vattr:attribute(ILR)), list(lustre@vdom@vnode:element(ILR))) -> lustre@vdom@vnode:element(ILR).
-doc(~" The `<cite>` element can be used to reference the title of a creative work,
 such as a book, a film, or a blog post. It is commonly used in tandem with
 the [`<blockquote>`](#blockquote) or [`<q>`](#q) elements to provide attribution.
 
 The `<cite>` element is one of many elements that can be used to attach
 additional semantics to a piece of text:
 
 - `<b>` to draw additional attention.
 - `<em>` for adding emphasis.
 - `<i>` to indicate a different voice or mood.
 - `<mark>` for highlighting text.
 - `<strong>` to indicate greater importance.
 - `<u>` for non-textual annotations.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/cite
 ").
cite(Attrs, Children) ->
    lustre@element:element(~"cite", Attrs, Children).

-spec code(list(lustre@vdom@vattr:attribute(ILX)), list(lustre@vdom@vnode:element(ILX))) -> lustre@vdom@vnode:element(ILX).
-doc(~" The `<code>` element is used to represent a fragment of computer code, such
 as a function name or a variable, embedded in a larger block of text. 
 
 To include larger snippets of code or entire files, you can wrap a `<code>`
 element inside a [`<pre>`](#pre) element.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/code
 ").
code(Attrs, Children) ->
    lustre@element:element(~"code", Attrs, Children).

-spec data(list(lustre@vdom@vattr:attribute(IMD)), list(lustre@vdom@vnode:element(IMD))) -> lustre@vdom@vnode:element(IMD).
-doc(~" You can use the `<data>` element to provide a machine-readable value for a
 piece of content, such as a product id or numerical value.
 
 Note that when representing a date or time, the [`<time>`](#time) element must
 be used instead.
 
 Common attributes include: [`value`](../attribute.html#value).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/data
 ").
data(Attrs, Children) ->
    lustre@element:element(~"data", Attrs, Children).

-spec dfn(list(lustre@vdom@vattr:attribute(IMJ)), list(lustre@vdom@vnode:element(IMJ))) -> lustre@vdom@vnode:element(IMJ).
-doc(~" The `<dfn>` element is used to indicate the term that is being defined in an
 enclosing paragraph. You should use this when you're introducing a new term
 with a definition.
 
 Common attributes include: [`title`](../attribute.html#title).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/dfn
 ").
dfn(Attrs, Children) ->
    lustre@element:element(~"dfn", Attrs, Children).

-spec em(list(lustre@vdom@vattr:attribute(IMP)), list(lustre@vdom@vnode:element(IMP))) -> lustre@vdom@vnode:element(IMP).
-doc(~" The `<em>` element indicates stress or emphasis of the enclosed text. Browsers
 will typically style `<em>` elements with italicised text, but it's important
 _not_ to use `<em>` purely for styling purposes. A good rule of thumb is to
 consider how the text would be read aloud
 
 The `<em>` element is one of many elements that can be used to attach additional
 semantics to a piece of text:
 
 - `<b>` to draw additional attention.
 - `<cite>` for citing a reference or source.
 - `<i>` to indicate a different voice or mood.
 - `<mark>` for highlighting text.
 - `<strong>` to indicate greater importance.
 - `<u>` for non-textual annotations.
 
 `<em>` elements can be nested inside one another, communicating greater levels
 of emphasis.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/em
 ").
em(Attrs, Children) ->
    lustre@element:element(~"em", Attrs, Children).

-spec i(list(lustre@vdom@vattr:attribute(IMV)), list(lustre@vdom@vnode:element(IMV))) -> lustre@vdom@vnode:element(IMV).
-doc(~" You can use the `<i>` element to represent a range of text that is distinct
 from the surrounding text, such as prose in an alternative voice, internal
 thoughts, idiomatic phrases from another language (such as _et cetera_), or
 technical terms.
 
 The `<i>` element is one of many elements that can be used to attach additional
 semantics to a piece of text:
 
 - `<b>` to draw additional attention.
 - `<cite>` for citing a reference or source.
 - `<em>` for adding emphasis.
 - `<mark>` for highlighting text.
 - `<strong>` to indicate greater importance.
 - `<u>` for non-textual annotations.
 
 By default browsers will style `<i>` elements with italicised text, and in
 older HTML specifications the `<i>` element was used only for styling purposes.
 In modern HTML, however, it's important to use this element when its _semantics_
 are appropriate.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/i
 ").
i(Attrs, Children) ->
    lustre@element:element(~"i", Attrs, Children).

-spec kbd(list(lustre@vdom@vattr:attribute(INB)), list(lustre@vdom@vnode:element(INB))) -> lustre@vdom@vnode:element(INB).
-doc(~" The `<kbd>` element represents user input, typically from a keyboard. Common
 use cases include showing keyboard shortcuts or terminal commands.
 
 `<kbd>` elements can be nested inside one another to indicate individual key
 presses or units of input.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/kbd
 ").
kbd(Attrs, Children) ->
    lustre@element:element(~"kbd", Attrs, Children).

-spec mark(list(lustre@vdom@vattr:attribute(INH)), list(lustre@vdom@vnode:element(INH))) -> lustre@vdom@vnode:element(INH).
-doc(~" The `<mark>` element represents a fragment of text which is highlighted for
 reference purposes. You can imagine this element functioning similar to using
 a highlighter when taking notes or reading a document. The `<mark>` element
 is one of many elements that can be used to attach additional semantics to
 a piece of text:
 
 - `<b>` to draw additional attention.
 - `<cite>` for citing a reference or source.
 - `<em>` for adding emphasis.
 - `<i>` to indicate a different voice or mood.
 - `<strong>` to indicate greater importance.
 - `<u>` for non-textual annotations.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/mark
 ").
mark(Attrs, Children) ->
    lustre@element:element(~"mark", Attrs, Children).

-spec q(list(lustre@vdom@vattr:attribute(INN)), list(lustre@vdom@vnode:element(INN))) -> lustre@vdom@vnode:element(INN).
-doc(~" The `<q>` element is the inline version of [`<blockquote>`](#blockquote) and
 is used to embed a short inline quotation in the surrounding text.
 
 Common attributes include: [`cite`](../attribute.html#cite).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/q
 ").
q(Attrs, Children) ->
    lustre@element:element(~"q", Attrs, Children).

-spec rp(list(lustre@vdom@vattr:attribute(INT)), list(lustre@vdom@vnode:element(INT))) -> lustre@vdom@vnode:element(INT).
-doc(~" The `<rp>` element is used in combination with the [`<ruby>`](#ruby) and
 [`<rt>`](#rt) elements to render ruby annotations properly. You should use
 the `<rp>` element to wrap [`<rt>`](#rt) annotations in parentheses.
 
 The browser will correctly omit these parenthesis if it supports ruby annotations,
 while providing a fallback for browsers that do not.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/rp
 ").
rp(Attrs, Children) ->
    lustre@element:element(~"rp", Attrs, Children).

-spec rt(list(lustre@vdom@vattr:attribute(INZ)), list(lustre@vdom@vnode:element(INZ))) -> lustre@vdom@vnode:element(INZ).
-doc(~" You should use the `<rt>` element in combination with the [`<ruby>`](#ruby)
 at [`<rp>`](#rp) elements to provide ruby annotations for East Asian typography,
 for example by providing Japanese furigana or Chinese pinyin.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/rt
 ").
rt(Attrs, Children) ->
    lustre@element:element(~"rt", Attrs, Children).

-spec ruby(list(lustre@vdom@vattr:attribute(IOF)), list(lustre@vdom@vnode:element(IOF))) -> lustre@vdom@vnode:element(IOF).
-doc(~" The `<ruby>` element is used in combination with the [`<rt>`](#rt) and [`<rp>`](#rp)
 elements to wrap East Asian typography with annotations such as Japanese
 furigana or Chinese pinyin.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/ruby
 ").
ruby(Attrs, Children) ->
    lustre@element:element(~"ruby", Attrs, Children).

-spec s(list(lustre@vdom@vattr:attribute(IOL)), list(lustre@vdom@vnode:element(IOL))) -> lustre@vdom@vnode:element(IOL).
-doc(~" The `<s>` element represents text that is no longer accurate or relevant.
 Browsers typically render this as strikethrough text.
 
 To represent document edits you should use the [`<del>`](#del) and [`<ins>`](#ins)
 elements instead.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/s
 ").
s(Attrs, Children) ->
    lustre@element:element(~"s", Attrs, Children).

-spec samp(list(lustre@vdom@vattr:attribute(IOR)), list(lustre@vdom@vnode:element(IOR))) -> lustre@vdom@vnode:element(IOR).
-doc(~" The `<samp>` element is used to represent example or quoted output from a
 computer program, such as the output of a command-line tool or a code
 snippet.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/samp
 ").
samp(Attrs, Children) ->
    lustre@element:element(~"samp", Attrs, Children).

-spec small(list(lustre@vdom@vattr:attribute(IOX)), list(lustre@vdom@vnode:element(IOX))) -> lustre@vdom@vnode:element(IOX).
-doc(~" You can use the `<small>` element to represent small print like copyright
 or legal notices.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/small
 ").
small(Attrs, Children) ->
    lustre@element:element(~"small", Attrs, Children).

-spec span(list(lustre@vdom@vattr:attribute(IPD)), list(lustre@vdom@vnode:element(IPD))) -> lustre@vdom@vnode:element(IPD).
-doc(~" The `<span>` element is a generic container for inline content that does not
 have any intrinsic semantics. When you want to change the presentation of
 some inline text and no semantic HTML element is appropriate, you can use a
 `<span>` to wrap the content and apply CSS styles as appropriate.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/span
 ").
span(Attrs, Children) ->
    lustre@element:element(~"span", Attrs, Children).

-spec strong(list(lustre@vdom@vattr:attribute(IPJ)), list(lustre@vdom@vnode:element(IPJ))) -> lustre@vdom@vnode:element(IPJ).
-doc(~" You should use the `<strong>` element to convey importance or urgency. The
 `<strong>` element is one of many elements that can be used to attach additional
 semantics to a piece of text:
 
 - `<b>` to draw additional attention.
 - `<cite>` for citing a reference or source.
 - `<em>` for adding emphasis.
 - `<i>` to indicate a different voice or mood.
 - `<mark>` for highlighting text.
 - `<u>` for non-textual annotations.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/strong
 ").
strong(Attrs, Children) ->
    lustre@element:element(~"strong", Attrs, Children).

-spec sub(list(lustre@vdom@vattr:attribute(IPP)), list(lustre@vdom@vnode:element(IPP))) -> lustre@vdom@vnode:element(IPP).
-doc(~" You can use the `<sub>` element to represent subscript text when marking up
 footnotes, chemical formulas, or mathematical expressions.
 
 This element should only be used for _typographic_ purposes: in cases where
 subscript text is desired for purely presentation purposes, CSS should be used
 instead.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/sub
 ").
sub(Attrs, Children) ->
    lustre@element:element(~"sub", Attrs, Children).

-spec sup(list(lustre@vdom@vattr:attribute(IPV)), list(lustre@vdom@vnode:element(IPV))) -> lustre@vdom@vnode:element(IPV).
-doc(~" You can use the `<sup>` element to represent superscript text such as exponents
 in mathematical expressions or ordinal numbers.
 
 This element should only be used for _typographic_ purposes: in cases where
 superscript text is desired for purely presentation purposes, CSS should be used
 instead.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/sup
 ").
sup(Attrs, Children) ->
    lustre@element:element(~"sup", Attrs, Children).

-spec time(list(lustre@vdom@vattr:attribute(IQB)), list(lustre@vdom@vnode:element(IQB))) -> lustre@vdom@vnode:element(IQB).
-doc(~" The `<time>` element is used to provide a machine-readable date or time for
 human-readable content such as a dates, times, or durations.
 
 Common attributes include: [`datetime`](../attribute.html#datetime).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/time
 ").
time(Attrs, Children) ->
    lustre@element:element(~"time", Attrs, Children).

-spec u(list(lustre@vdom@vattr:attribute(IQH)), list(lustre@vdom@vnode:element(IQH))) -> lustre@vdom@vnode:element(IQH).
-doc(~" The `<u>` element is used to provide non-textual annotations such as labeling
 a spelling mistake or providing a Chinese proper name mark. The `<u>` element
 is one of many elements that can be used to attach additional semantics to
 a piece of text:
 
 - `<b>` to draw additional attention.
 - `<cite>` for citing a reference or source.
 - `<em>` for adding emphasis.
 - `<i>` to indicate a different voice or mood.
 - `<mark>` for highlighting text.
 - `<strong>` to indicate greater importance.
 
 While browsers typically render `<u>` elements with an underline, it is important
 _not_ to use this element for presentation purposes. 
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/u
 ").
u(Attrs, Children) ->
    lustre@element:element(~"u", Attrs, Children).

-spec var(list(lustre@vdom@vattr:attribute(IQN)), list(lustre@vdom@vnode:element(IQN))) -> lustre@vdom@vnode:element(IQN).
-doc(~" You can use the `<var>` element to indicate the name of a variable when
 referencing computer code or writing a mathematical expression.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/var
 ").
var(Attrs, Children) ->
    lustre@element:element(~"var", Attrs, Children).

-spec wbr(list(lustre@vdom@vattr:attribute(IQT))) -> lustre@vdom@vnode:element(IQT).
-doc(~" The `<wbr>` element hints to the browser where it may optionally break up a
 word to improve line breaking. This is useful in cases where the line breaking
 rules would otherwise prevent a line break at a desirable location.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/wbr
 ").
wbr(Attrs) ->
    lustre@element:element(~"wbr", Attrs, []).

-spec area(list(lustre@vdom@vattr:attribute(IQX))) -> lustre@vdom@vnode:element(IQX).
-doc(~" The `<area>` element defines a clickable area within a [`<map>`](#map) element.
 
 Common attributes include: [`alt`](../attribute.html#alt), [`coords`](../attribute.html#coords), [`href`](../attribute.html#href),
 [`download`](../attribute.html#download), [`href`](../attribute.html#href),
 [`interestfor`](../attribute.html#interestfor), [`ping`](../attribute.html#ping),
 [`referrerpolicy`](../attribute.html#referrerpolicy), [`rel`](../attribute.html#rel),
 [`shape`](../attribute.html#shape), and [`target`](../attribute.html#target).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/area
 ").
area(Attrs) ->
    lustre@element:element(~"area", Attrs, []).

-spec audio(list(lustre@vdom@vattr:attribute(IRB)), list(lustre@vdom@vnode:element(IRB))) -> lustre@vdom@vnode:element(IRB).
-doc(~" You can use the `<audio>` element to embed sound and music content in a Web
 page. When combined with the [`<source>`](#source) element, you can provide
 multiple audio sources to handle browsers with different levels of support.
 
 Common attributes include: [`autoplay`](../attribute.html#autoplay), 
 [`controls`](../attribute.html#controls), [`controlslist`](../attribute.html#controlslist),
 [`crossorigin`](../attribute.html#crossorigin), [`disableremoteplayback`](../attribute.html#disableremoteplayback),
 [`loop`](../attribute.html#loop), [`preload`](../attribute.html#preload),
 and [`src`](../attribute.html#src).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/audio
 ").
audio(Attrs, Children) ->
    lustre@element:element(~"audio", Attrs, Children).

-spec img(list(lustre@vdom@vattr:attribute(IRH))) -> lustre@vdom@vnode:element(IRH).
-doc(~" You can use the `<img>` element to embed images in a Web page. You should
 _always_ include the [`alt`](../attribute.html#alt) attribute to provide a
 description of the image for screen readers and other assistive technologies.
 If the image is purely decorative, it is still important to include the `alt`
 attribute with an empty string.
 
 Common attributes include: [`alt`](../attribute.html#alt), [`crossorigin`](../attribute.html#crossorigin),
 [`decoding`](../attribute.html#decoding), [`elementtiming`](../attribute.html#elementtiming),
 [`fetchpriority`](../attribute.html#fetchpriority), [`height`](../attribute.html#height),
 [`ismap`](../attribute.html#ismap), [`loading`](../attribute.html#loading),
 [`referrerpolicy`](../attribute.html#referrerpolicy), [`sizes`](../attribute.html#sizes),
 [`src`](../attribute.html#src), [`srcset`](../attribute.html#srcset), and
 [`width`](../attribute.html#width).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/img
 ").
img(Attrs) ->
    lustre@element:element(~"img", Attrs, []).

-spec map(list(lustre@vdom@vattr:attribute(IRL)), list(lustre@vdom@vnode:element(IRL))) -> lustre@vdom@vnode:element(IRL).
-doc(~" The `<map>` element, used in conjunction with an [`<img>`](#img) and any number
 of [`<area>`](#area) elements, defines multiple clickable regions on an image.
 
 Common attributes include: [`name`](../attribute.html#name).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/map
 ").
map(Attrs, Children) ->
    lustre@element:element(~"map", Attrs, Children).

-spec track(list(lustre@vdom@vattr:attribute(IRR))) -> lustre@vdom@vnode:element(IRR).
-doc(~" You can use one or more `<track>` elements as children of either the [`<audio>`](#audio)
 or [`<video>`](#video) elements to provide timed subtitles or closed captions.
 
 Captions should be marked up using the [WebVTT format](https://developer.mozilla.org/en-US/docs/Web/API/WebVTT_API).
 
 Common attributes include: [`default`](../attribute.html#default), [`kind`](../attribute.html#kind),
 [`label`](../attribute.html#label), [`src`](../attribute.html#src), and
 [`srclang`](../attribute.html#srclang).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/track
 ").
track(Attrs) ->
    lustre@element:element(~"track", Attrs, []).

-spec video(list(lustre@vdom@vattr:attribute(IRV)), list(lustre@vdom@vnode:element(IRV))) -> lustre@vdom@vnode:element(IRV).
-doc(~" You can use the `<video>` element to embed a video in a Web page.
 
 Common attributes include: [`autoplay`](../attributes.html#autoplay), [`controls`](../attributes.html#controls),
 [`controlslist`](../attributes.html#controlslist), [`crossorigin`](../attributes.html#crossorigin),
 [`disablepictureinpicture`](../attributes.html#disablepictureinpicture),
 [`disableremoteplayback`](../attributes.html#disableremoteplayback),
 [`height`](../attributes.html#height), [`loading`](../attributes.html#loading),
 [`eager`](../attributes.html#eager), [`lazy`](../attributes.html#lazy),
 [`loop`](../attributes.html#loop), [`muted`](../attributes.html#muted),
 [`playsinline`](../attributes.html#playsinline), [`poster`](../attributes.html#poster),
 [`preload`](../attributes.html#preload), [`src`](../attributes.html#src), and
 [`width`](../attributes.html#width).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/video
 ").
video(Attrs, Children) ->
    lustre@element:element(~"video", Attrs, Children).

-spec embed(list(lustre@vdom@vattr:attribute(ISB))) -> lustre@vdom@vnode:element(ISB).
-doc(~" The `<embed>` element is a general container for external (typically non-HTML)
 content. In modern HTML, this element is typically superceded by more-specific
 elements such as [`<image>`](#img) or [`<video>`](#video).

 Common attributes include: [`height`](../attributes.html#height),
 [`src`](../attributes.html#src), [`type_`](../attributes.html#type_), and
 [`width`](../attributes.html#width).

 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/embed
").
embed(Attrs) ->
    lustre@element:element(~"embed", Attrs, []).

-spec iframe(list(lustre@vdom@vattr:attribute(ISF))) -> lustre@vdom@vnode:element(ISF).
-doc(~" The `<iframe>` element can be used to embed another HTML document on the
 current page. It is commonly used to embed widgets from other platforms
 such as social media posts or video players without requiring JavaScript
 libraries.

 Common attributes include: [`allow`](../attribute.html#allow),
 [`allowfullscreen`](../attribute.html#allowfullscreen), [`height`](../attribute.html#height),
 [`loading`](../attribute.html#loading), [`name`](../attribute.html#name),
 [`sandbox`](../attribute.html#sandbox), [`src`](../attribute.html#src),
 [`srcdoc`](../attribute.html#srcdoc), and [`width`](../attribute.html#width).
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/iframe
").
iframe(Attrs) ->
    lustre@element:element(~"iframe", Attrs, []).

-spec object(list(lustre@vdom@vattr:attribute(ISJ))) -> lustre@vdom@vnode:element(ISJ).
-doc(~" Like [`<embed>`](#embed), the `<object>` element describes an external resource
 that the browser may embed on the page. In many cases this element is
 superceded by more-specific elements such as [`<image>`](#img) or [`<iframe>`](#iframe),
 but in some contexts it may be used to embed PDFs in browsers that support it.

 Common attributes include: [`data`](../attributes.html#data),
 [`form`](../attributes.html#form), [`height`](../attributes.html#height),
 [`name`](../attributes.html#name), [`type_`](../attributes.html#type_), and
 [`width`](../attributes.html#width).

 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/object
").
object(Attrs) ->
    lustre@element:element(~"object", Attrs, []).

-spec picture(list(lustre@vdom@vattr:attribute(ISN)), list(lustre@vdom@vnode:element(ISN))) -> lustre@vdom@vnode:element(ISN).
-doc(~" The `<picture>` element contains zero or more [`<source>`](#source) elements
 and one [`<img>`](#img) element. This lets you provide different images for
 device screen sizes, or provide the same image in multiple formats for wider
 browser support.
 
 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/picture
").
picture(Attrs, Children) ->
    lustre@element:element(~"picture", Attrs, Children).

-spec portal(list(lustre@vdom@vattr:attribute(IST))) -> lustre@vdom@vnode:element(IST).
portal(Attrs) ->
    lustre@element:element(~"portal", Attrs, []).

-spec source(list(lustre@vdom@vattr:attribute(ISX))) -> lustre@vdom@vnode:element(ISX).
-doc(~" The `<source>` element specifies one or more media resources for a
 [`<picture>`](#picture), [`<audio>`](#audio), or [`<video>`](#video) element.
 Because the browser automatically chooses the first source it supports, multiple
 `<source>` elements can be used to link to more-modern file formats while
 providing graceful fallback options for older browsers.

 Common attributes include: [`height`](../attributes.html#height),
 [`media`](../attributes.html#media), [`sizes`](../attributes.html#sizes),
 [`src`](../attributes.html#src), [`srcset`](../attributes.html#srcset),
 [`type_`](../attributes.html#type_), and [`width`](../attributes.html#width).

 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/source
").
source(Attrs) ->
    lustre@element:element(~"source", Attrs, []).

-spec math(list(lustre@vdom@vattr:attribute(ITB)), list(lustre@vdom@vnode:element(ITB))) -> lustre@vdom@vnode:element(ITB).
math(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/1998/Math/MathML", ~"math", Attrs, Children).

-spec svg(list(lustre@vdom@vattr:attribute(ITH)), list(lustre@vdom@vnode:element(ITH))) -> lustre@vdom@vnode:element(ITH).
svg(Attrs, Children) ->
    lustre@element:namespaced(~"http://www.w3.org/2000/svg", ~"svg", Attrs, Children).

-spec canvas(list(lustre@vdom@vattr:attribute(ITN))) -> lustre@vdom@vnode:element(ITN).
canvas(Attrs) ->
    lustre@element:element(~"canvas", Attrs, []).

-spec noscript(list(lustre@vdom@vattr:attribute(ITR)), list(lustre@vdom@vnode:element(ITR))) -> lustre@vdom@vnode:element(ITR).
noscript(Attrs, Children) ->
    lustre@element:element(~"noscript", Attrs, Children).

-spec script(list(lustre@vdom@vattr:attribute(ITX)), binary()) -> lustre@vdom@vnode:element(ITX).
script(Attrs, Js) ->
    lustre@element:unsafe_raw_html(~"", ~"script", Attrs, Js).

-spec del(list(lustre@vdom@vattr:attribute(IUB)), list(lustre@vdom@vnode:element(IUB))) -> lustre@vdom@vnode:element(IUB).
del(Attrs, Children) ->
    lustre@element:element(~"del", Attrs, Children).

-spec ins(list(lustre@vdom@vattr:attribute(IUH)), list(lustre@vdom@vnode:element(IUH))) -> lustre@vdom@vnode:element(IUH).
ins(Attrs, Children) ->
    lustre@element:element(~"ins", Attrs, Children).

-spec caption(list(lustre@vdom@vattr:attribute(IUN)), list(lustre@vdom@vnode:element(IUN))) -> lustre@vdom@vnode:element(IUN).
caption(Attrs, Children) ->
    lustre@element:element(~"caption", Attrs, Children).

-spec col(list(lustre@vdom@vattr:attribute(IUT))) -> lustre@vdom@vnode:element(IUT).
col(Attrs) ->
    lustre@element:element(~"col", Attrs, []).

-spec colgroup(list(lustre@vdom@vattr:attribute(IUX)), list(lustre@vdom@vnode:element(IUX))) -> lustre@vdom@vnode:element(IUX).
colgroup(Attrs, Children) ->
    lustre@element:element(~"colgroup", Attrs, Children).

-spec table(list(lustre@vdom@vattr:attribute(IVD)), list(lustre@vdom@vnode:element(IVD))) -> lustre@vdom@vnode:element(IVD).
table(Attrs, Children) ->
    lustre@element:element(~"table", Attrs, Children).

-spec tbody(list(lustre@vdom@vattr:attribute(IVJ)), list(lustre@vdom@vnode:element(IVJ))) -> lustre@vdom@vnode:element(IVJ).
tbody(Attrs, Children) ->
    lustre@element:element(~"tbody", Attrs, Children).

-spec td(list(lustre@vdom@vattr:attribute(IVP)), list(lustre@vdom@vnode:element(IVP))) -> lustre@vdom@vnode:element(IVP).
td(Attrs, Children) ->
    lustre@element:element(~"td", Attrs, Children).

-spec tfoot(list(lustre@vdom@vattr:attribute(IVV)), list(lustre@vdom@vnode:element(IVV))) -> lustre@vdom@vnode:element(IVV).
tfoot(Attrs, Children) ->
    lustre@element:element(~"tfoot", Attrs, Children).

-spec th(list(lustre@vdom@vattr:attribute(IWB)), list(lustre@vdom@vnode:element(IWB))) -> lustre@vdom@vnode:element(IWB).
th(Attrs, Children) ->
    lustre@element:element(~"th", Attrs, Children).

-spec thead(list(lustre@vdom@vattr:attribute(IWH)), list(lustre@vdom@vnode:element(IWH))) -> lustre@vdom@vnode:element(IWH).
thead(Attrs, Children) ->
    lustre@element:element(~"thead", Attrs, Children).

-spec tr(list(lustre@vdom@vattr:attribute(IWN)), list(lustre@vdom@vnode:element(IWN))) -> lustre@vdom@vnode:element(IWN).
tr(Attrs, Children) ->
    lustre@element:element(~"tr", Attrs, Children).

-spec button(list(lustre@vdom@vattr:attribute(IWT)), list(lustre@vdom@vnode:element(IWT))) -> lustre@vdom@vnode:element(IWT).
button(Attrs, Children) ->
    lustre@element:element(~"button", Attrs, Children).

-spec datalist(list(lustre@vdom@vattr:attribute(IWZ)), list(lustre@vdom@vnode:element(IWZ))) -> lustre@vdom@vnode:element(IWZ).
datalist(Attrs, Children) ->
    lustre@element:element(~"datalist", Attrs, Children).

-spec fieldset(list(lustre@vdom@vattr:attribute(IXF)), list(lustre@vdom@vnode:element(IXF))) -> lustre@vdom@vnode:element(IXF).
fieldset(Attrs, Children) ->
    lustre@element:element(~"fieldset", Attrs, Children).

-spec form(list(lustre@vdom@vattr:attribute(IXL)), list(lustre@vdom@vnode:element(IXL))) -> lustre@vdom@vnode:element(IXL).
form(Attrs, Children) ->
    lustre@element:element(~"form", Attrs, Children).

-spec input(list(lustre@vdom@vattr:attribute(IXR))) -> lustre@vdom@vnode:element(IXR).
input(Attrs) ->
    lustre@element:element(~"input", Attrs, []).

-spec label(list(lustre@vdom@vattr:attribute(IXV)), list(lustre@vdom@vnode:element(IXV))) -> lustre@vdom@vnode:element(IXV).
label(Attrs, Children) ->
    lustre@element:element(~"label", Attrs, Children).

-spec legend(list(lustre@vdom@vattr:attribute(IYB)), list(lustre@vdom@vnode:element(IYB))) -> lustre@vdom@vnode:element(IYB).
legend(Attrs, Children) ->
    lustre@element:element(~"legend", Attrs, Children).

-spec meter(list(lustre@vdom@vattr:attribute(IYH)), list(lustre@vdom@vnode:element(IYH))) -> lustre@vdom@vnode:element(IYH).
meter(Attrs, Children) ->
    lustre@element:element(~"meter", Attrs, Children).

-spec optgroup(list(lustre@vdom@vattr:attribute(IYN)), list(lustre@vdom@vnode:element(IYN))) -> lustre@vdom@vnode:element(IYN).
optgroup(Attrs, Children) ->
    lustre@element:element(~"optgroup", Attrs, Children).

-spec option(list(lustre@vdom@vattr:attribute(IYT)), binary()) -> lustre@vdom@vnode:element(IYT).
option(Attrs, Label) ->
    lustre@element:element(~"option", Attrs, [lustre@element:text(Label)]).

-spec output(list(lustre@vdom@vattr:attribute(IYX)), list(lustre@vdom@vnode:element(IYX))) -> lustre@vdom@vnode:element(IYX).
output(Attrs, Children) ->
    lustre@element:element(~"output", Attrs, Children).

-spec progress(list(lustre@vdom@vattr:attribute(IZD)), list(lustre@vdom@vnode:element(IZD))) -> lustre@vdom@vnode:element(IZD).
progress(Attrs, Children) ->
    lustre@element:element(~"progress", Attrs, Children).

-spec select(list(lustre@vdom@vattr:attribute(IZJ)), list(lustre@vdom@vnode:element(IZJ))) -> lustre@vdom@vnode:element(IZJ).
select(Attrs, Children) ->
    lustre@element:element(~"select", Attrs, Children).

-spec textarea(list(lustre@vdom@vattr:attribute(IZP)), binary()) -> lustre@vdom@vnode:element(IZP).
textarea(Attrs, Content) ->
    lustre@element:element(~"textarea", [lustre@attribute:property(~"value", gleam@json:string(Content)) | Attrs], [lustre@element:text(Content)]).

-spec details(list(lustre@vdom@vattr:attribute(IZT)), list(lustre@vdom@vnode:element(IZT))) -> lustre@vdom@vnode:element(IZT).
-doc(~" The `<details>` element, also known as a \"disclosure\", provides a control to
 show or hide additional content. It should contain a [`<summary>`](#summary)
 element as its first child which is always visible and serves as the accessible
 description of the content that will be revealed.

 Common attributes include: [`open`](../attributes.html#open).

 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/details
").
details(Attrs, Children) ->
    lustre@element:element(~"details", Attrs, Children).

-spec dialog(list(lustre@vdom@vattr:attribute(IZZ)), list(lustre@vdom@vnode:element(IZZ))) -> lustre@vdom@vnode:element(IZZ).
-doc(~" The `<dialog>` element is a container for content that sits above the document,
 such as modals, inspectors, or control panels. For modals, the dialog must be
 opened _imperatively_ by calling the `showModal()` method instead of relying
 on the `open` attribute.

 Common attributes include: [`closedby`](../attributes.html#closedby) and
 [`open`](../attributes.html#open).

 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/dialog
").
dialog(Attrs, Children) ->
    lustre@element:element(~"dialog", Attrs, Children).

-spec summary(list(lustre@vdom@vattr:attribute(JAF)), list(lustre@vdom@vnode:element(JAF))) -> lustre@vdom@vnode:element(JAF).
-doc(~" The `<summary>` element provides the interactive toggle for a [`<details>`](#details)
 element. This element is used as the accessible description of a [`<details>`](#details)
 element so it's important that its content describes or summarises whatever 
 the `<details>` element contains.

 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/summary
").
summary(Attrs, Children) ->
    lustre@element:element(~"summary", Attrs, Children).

-spec slot(list(lustre@vdom@vattr:attribute(JAL)), list(lustre@vdom@vnode:element(JAL))) -> lustre@vdom@vnode:element(JAL).
-doc(~" The `<slot>` element acts as a placeholder or hole inside a shadow DOM tree.
 Slots are how content is passed into a custom element or a Lustre component.
 By giving the slot a name, a custom element can specify multiple holes for
 content to be slotted into.

 The children rendered inside a `<slot>` element are used as fallback content
 when no content has been assigned to the slot by a parent element.
 
 Common attributes include: [`name`](../attributes.html#name).

 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/slot
").
slot(Attrs, Fallback) ->
    lustre@element:element(~"slot", Attrs, Fallback).

-spec template(list(lustre@vdom@vattr:attribute(JAR)), list(lustre@vdom@vnode:element(JAR))) -> lustre@vdom@vnode:element(JAR).
-doc(~" The `<template>` element holds HTML that is not immediately rendered, and 
 instead can be cloned by JavaScript or used when server-rendering a custom
 element.

 Common attributes include: [`shadowrootmode`](../attributes.html#shadowrootmode),
 [`shadowrootclonable`](../attributes.html#shadowrootclonable),
 [`shadowrootdelegatesfocus`](../attributes.html#shadowrootdelegatesfocus), and
 [`shadowrootserializable`](../attributes.html#shadowrootserializable).

 See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/template
").
template(Attrs, Children) ->
    lustre@element:element(~"template", Attrs, Children).

