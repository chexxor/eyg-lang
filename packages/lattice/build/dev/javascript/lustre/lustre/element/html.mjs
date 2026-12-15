import * as $json from "../../../gleam_json/gleam/json.mjs";
import { List$Empty$const as $List$Empty$const, prepend as listPrepend } from "../../gleam.mjs";
import * as $attribute from "../../lustre/attribute.mjs";
import * as $element from "../../lustre/element.mjs";
import { element, namespaced } from "../../lustre/element.mjs";
import * as $constants from "../../lustre/internals/constants.mjs";

/**
 * The `<html>` element is the root of an HTML document. When server rendering
 * a page with Lustre, it's important to always start with the `<html>` element
 * and its two child elements: [`<head>`](#head) and [`<body>`](#body).
 * 
 * Common attributes include: [`lang`](../attributes.html#lang).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/html
 */
export function html(attrs, children) {
  return element("html", attrs, children);
}

/**
 * Renders a plain text node. For example, to produce the following HTML...
 * 
 * ```html
 * <h1>
 *   Hello, Lucy!
 * </h1>
 * ```
 * 
 * ... you would write:
 * 
 * ```gleam
 * html.h1([], [
 *   html.text("Hello, Lucy!"),
 * ])
 * ```
 */
export function text(content) {
  return $element.text(content);
}

/**
 * The `<base>` element lets you change the base URL for all relative URLs in
 * the document. 
 * 
 * Common attributes include: [`href`](../attributes.html#href) and
 * [`target`](../attributes.html#target).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/base
 */
export function base(attrs) {
  return element("base", attrs, $constants.empty_list);
}

/**
 * The `<head>` element contains metadata and links to other resources like
 * scripts and stylesheets. The content of the `<head>` element is not displayed
 * to the user but is instead is provided for machine processing.
 * 
 * When server rendering a page with Lustre, it's important to always start with
 * the [`<html>`](#html) element and its two child elements: `<head>`] and
 * [`<body>`](#body).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/head
 */
export function head(attrs, children) {
  return element("head", attrs, children);
}

/**
 * You can use the `<link>` element to include external resources like stylesheets,
 * fonts, and icons for mobile devices.
 * 
 * Common attributes include: [`as_`](../attributes.html#as_),
 * [`blocking`](../attributes.html#blocking),
 * [`crossorigin`](../attributes.html#crossorigin),
 * [`disabled`](../attributes.html#disabled),
 * [`fetchpriority`](../attributes.html#fetchpriority),
 * [`href`](../attributes.html#href),
 * [`hreflang`](../attributes.html#hreflang),
 * [`imagesizes`](../attributes.html#imagesizes),
 * [`imagesrcset`](../attributes.html#imagesrcset),
 * [`integrity`](../attributes.html#integrity),
 * [`media`](../attributes.html#media),
 * [`referrerpolicy`](../attributes.html#referrerpolicy),
 * [`rel`](../attributes.html#rel),
 * [`sizes`](../attributes.html#sizes),
 * [`title`](../attributes.html#title),
 * [`type_`](../attributes.html#type_).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/link
 */
export function link(attrs) {
  return element("link", attrs, $constants.empty_list);
}

/**
 * The `<meta>` element is used to provide arbitrary metadata about the document
 * that cannot be represented by existing more-specific elements. The kind of
 * metadata being provided depends on which one of the follow attributes is used:
 * 
 * - [`name`](../attributes.html#name) means the element is providing metadata
 *   about the entire page, such as the author, its description, or some keywords.
 * 
 * - [`http_equiv`](../attributes.html#http_equiv) is used to simulate certain
 *   HTTP headers as if the response that returned the HTML document included them.
 * 
 * - The [`charset`](../attributes.html#charset) attribute specifies the character
 *   encoding for the HTML document.
 * 
 * - [`itemprop`](../attributes.html#itemprop) is used to specify machine-readable
 *   microdata that may be used by search engines and crawlers to better-understand
 *   the content.
 * 
 * Common attributes include: [`charset`](../attributes.html#charset),
 * [`content`](../attributes.html#content),
 * [`http_equiv`](../attributes.html#http_equiv),
 * [`media`](../attributes.html#media),
 * [`name`](../attributes.html#name),
 * [`itemprop`](../attributes.html#itemprop).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/meta
 */
export function meta(attrs) {
  return element("meta", attrs, $constants.empty_list);
}

/**
 * The `<style>` element is used to embed CSS styles on the page without linking
 * to an external stylesheet. Style elements are most commonly placed in the
 * [`<head>`](#head) of the document, but can also appear elsewhere in the
 * [`<body>`](#body) when making use of the [`@scope`](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@scope)
 * rule.
 * 
 * Common attributes include: [`blocking`](../attributes.html#blocking),
 * [`media`](../attributes.html#media),
 * [`nonce`](../attributes.html#nonce),
 * [`title`](../attributes.html#title).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/style
 */
export function style(attrs, css) {
  return $element.unsafe_raw_html("", "style", attrs, css);
}

/**
 * The `<title>` element should appear in the [`<head>`](#head) of every HTML
 * document. It is displayed in the browser's title bar, used by search engines,
 * and announced by accessibility tools.
 * 
 * The content of the `<title>` element should be plain text and any HTML tags
 * will be ignored.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/title
 */
export function title(attrs, content) {
  return element("title", attrs, listPrepend(text(content), $List$Empty$const));
}

/**
 * The `<body>` element contains the human-readable content of an HTML document.
 * It is always a direct child of the [`<html>`](#html) element and should be
 * accompanied by a single [`<head>`](#head) element.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/body
 */
export function body(attrs, children) {
  return element("body", attrs, children);
}

/**
 * One of many semantic HTML elements that make your content more-accessible
 * and easier to understand for search engines and other automations. The
 * `<address>` element contains _contact information_ for a person, group, or
 * organisation. This _may_ be a physical address, but it may also be an email
 * address, phone number, URL, social media handle, or any other form of contact
 * information.
 * 
 * Semantically, the `<address>` element provides contact information for its
 * _furthest_ [`<article>`](#article) or [`<body>`](#body) ancestor, and should
 * not be used to provide general contact information unrelated to those elements.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/address
 */
export function address(attrs, children) {
  return element("address", attrs, children);
}

/**
 * An `<article>` represents self-contained content that could be independently
 * understood or distributed without the context of the rest of the document.
 * Although the name of the element implies long-form content, its suitable for
 * a wide range of content such as forum posts, product cards, and other small
 * widgets.
 * 
 * Articles may be nested. For example a weather card could be an `<article>`
 * containing multiple nested `<article>` elements for each daily forecast.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/article
 */
export function article(attrs, children) {
  return element("article", attrs, children);
}

/**
 * The `<aside>` element represents content that is tangentially related to the
 * main content of the document, such as sidebars, pull quotes, or ads.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/aside
 */
export function aside(attrs, children) {
  return element("aside", attrs, children);
}

/**
 * The `<footer>` element can be used to include author information, copyright
 * notices, links to related documents, and other information about the containing
 * document or sectioning element (such as an [`<article>`](#article) or
 * [`<section>`](#section)).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/footer
 */
export function footer(attrs, children) {
  return element("footer", attrs, children);
}

/**
 * When not nested within a sectioning element such as [`<main>`](#main) or
 * [`<article>`](#article), the `<header>` element represents a site-wide banner
 * typically containing the site logo, search features, and global navigation.
 * 
 * When nested within a sectioning element, the `<header>` element becomes a
 * container for introductory content or navigational aids related specifically
 * to that section.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/header
 */
export function header(attrs, children) {
  return element("header", attrs, children);
}

/**
 * The heading elements `<h1>` through [`<h6>`](#h6) represent the six levels
 * of section headings in a document. Headings are a _crucial_ navigation aid
 * for screen readers and as such it is important that headings correctly form
 * a hierarchical structure without skipping levels.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 */
export function h1(attrs, children) {
  return element("h1", attrs, children);
}

/**
 * The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 * of section headings in a document. Headings are a _crucial_ navigation aid
 * for screen readers and as such it is important that headings correctly form
 * a hierarchical structure without skipping levels.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 */
export function h2(attrs, children) {
  return element("h2", attrs, children);
}

/**
 * The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 * of section headings in a document. Headings are a _crucial_ navigation aid
 * for screen readers and as such it is important that headings correctly form
 * a hierarchical structure without skipping levels.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 */
export function h3(attrs, children) {
  return element("h3", attrs, children);
}

/**
 * The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 * of section headings in a document. Headings are a _crucial_ navigation aid
 * for screen readers and as such it is important that headings correctly form
 * a hierarchical structure without skipping levels.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 */
export function h4(attrs, children) {
  return element("h4", attrs, children);
}

/**
 * The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 * of section headings in a document. Headings are a _crucial_ navigation aid
 * for screen readers and as such it is important that headings correctly form
 * a hierarchical structure without skipping levels.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 */
export function h5(attrs, children) {
  return element("h5", attrs, children);
}

/**
 * The heading elements [`<h1>`](#h1) through [`<h6>`](#h6) represent the six levels
 * of section headings in a document. Headings are a _crucial_ navigation aid
 * for screen readers and as such it is important that headings correctly form
 * a hierarchical structure without skipping levels.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/heading_elements
 */
export function h6(attrs, children) {
  return element("h6", attrs, children);
}

/**
 * The `<hgroup`> element can be used to group a single heading element with
 * one or more [paragraphs](#p) acting as subheadings, alternative titles, or
 * taglines.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/hgroup
 */
export function hgroup(attrs, children) {
  return element("hgroup", attrs, children);
}

/**
 * The `<main>` element contains the main content of the page. It should be 
 * content unique to that page and not include shared or repeated elements
 * like sidebars or navigation menus.
 * 
 * There should only be one visible `<main>` element on the page.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/main
 */
export function main(attrs, children) {
  return element("main", attrs, children);
}

/**
 * The `<nav>` element represents content whose primary purpose is to provide
 * links to content either on the page or elsewhere. Using the `<nav>` element
 * where appropriate can help screen readers and other user agents better-present
 * the page by, for example, omitting navigational content from the main reading
 * flow.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/nav
 */
export function nav(attrs, children) {
  return element("nav", attrs, children);
}

/**
 * A `<section>` is the most general sectioning element. It represents a standalone
 * section of content without any additional semantics. Because of that, it's
 * important that each `<section>` _always_ has a heading to identify its content.
 * 
 * Before using a `<section>`, consider whether a more-specific element can be
 * used such as [`<article>`](#article), [`<aside>`](#aside), [`<main>`](#main),
 * or [`<nav>`](#nav).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/section
 */
export function section(attrs, children) {
  return element("section", attrs, children);
}

/**
 * The `<search>` sectioning element identifies its content as a collection of
 * controls or other content specifically related to search or filtering
 * functionality.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/search
 */
export function search(attrs, children) {
  return element("search", attrs, children);
}

/**
 * Use the `<blockquote>` element to render an extended or visually distinct
 * quotation.
 * 
 * Common attributes include: [`cite`](../attribute.html#cite)
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/blockquote
 */
export function blockquote(attrs, children) {
  return element("blockquote", attrs, children);
}

/**
 * The `<dd>` element provides a description or definition for a preceding
 * [term](#dt) in a [description list](#dl).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/dd
 */
export function dd(attrs, children) {
  return element("dd", attrs, children);
}

/**
 * A `<div>` is a generic container with no special meaning or semantics. These
 * elements are primarily used for grouping and styling content with CSS.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/div
 */
export function div(attrs, children) {
  return element("div", attrs, children);
}

/**
 *
 */
export function dl(attrs, children) {
  return element("dl", attrs, children);
}

/**
 * The `<dt>` element represents a term in a [description list](#dl) that will
 * be defined by a subsequent [`<dd>`](#dd) element.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/dt
 */
export function dt(attrs, children) {
  return element("dt", attrs, children);
}

/**
 * The `<figcaption>` element is used inside a [`<figure>`](#figure) to provide
 * a caption or legend for the figure. It is also used by assistive technologies
 * to provide a description of the figure and is therefore important to include
 * when content such as a chart would otherwise lack a textual description.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/figcaption
 */
export function figcaption(attrs, children) {
  return element("figcaption", attrs, children);
}

/**
 * The `<figure>` element is used to represent self-contained content such as
 * an image or code snippet that is referenced in the main content but could be
 * understood independently too.
 * 
 * For figures containing charts, code snippets, quotes, or other content that
 * may not have an inherent textual description, it is important to include a
 * [`<figcaption>`](#figcaption) element to provide a description for assistive
 * technologies.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/figure
 */
export function figure(attrs, children) {
  return element("figure", attrs, children);
}

/**
 * The `<hr>` element marks a thematic break between two elements. It should not
 * be used as a generic divider between elements or controls.
 * 
 * Additionally, the `<hr>` element may be used inside a [`<select>`](#select)
 * to separate groups of options within the dropdown menu.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/hr
 */
export function hr(attrs) {
  return element("hr", attrs, $constants.empty_list);
}

/**
 * The `<li>` element represents one item in an [ordered](#ol) list, an [unordered](#ul)
 * list, or a [`<menu>`](#menu). The `<li>` element must be a _direct_ child of
 * one of these elements in order to be valid HTML.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/li
 */
export function li(attrs, children) {
  return element("li", attrs, children);
}

/**
 * The `<menu>` element is equivalent to the [`<ul>`](#ul) element and represents
 * an unordered list of items. You might prefer to use this in your markup to
 * contain a list of commands or controls rather than a bulleted list used in
 * prose.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/menu
 */
export function menu(attrs, children) {
  return element("menu", attrs, children);
}

/**
 * The `<ol>` element represents an _ordered_ list of content such that rearranging
 * the items would change or destroy the meaning of the list.
 * 
 * Common attributes include: [`reversed`](../attribute.html#reversed),
 * [`start`](../attribute.html#start), and [`type`](../attribute.html#type).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/ol
 */
export function ol(attrs, children) {
  return element("ol", attrs, children);
}

/**
 * The `<p>` element represents a paragraph of text. Breaking your content up
 * into separate paragraphs improves readability for sighted users, but also
 * improves the experience for users of assistive technologies too as it makes
 * it possible to quickly skim through the content.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/p
 */
export function p(attrs, children) {
  return element("p", attrs, children);
}

/**
 * You can use the `<pre>` element to display text exactly as it is provided,
 * without any additional formatting or interpretation. The `<pre>` element is
 * commonly used as a container for semantic elements such as [`<code>`] or
 * [`<samp>`](#samp).
 * 
 * Because the formatting of `<pre>` text is typically an important part of its
 * meaning, you should think about how users of screen readers and other assistive
 * technologies will understand your content. One common approach is to wrap
 * the `<pre>` element in a [`<figure>`](#figure) element and then provide a
 * descriptive [`<figcaption>`](#figcaption) that can be read by assistive
 * technologies.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/pre
 */
export function pre(attrs, children) {
  return element("pre", attrs, children);
}

/**
 * The `<ul>` element represents an _unordered_ list of content such that the
 * order of the items does not carry any special meaning. It is equivalent to
 * the [`<menu>`](#menu) element but may be preferable in prose and other content
 * where a bulleted list makes more sense than a menu of options.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/ul
 */
export function ul(attrs, children) {
  return element("ul", attrs, children);
}

/**
 * When paired with the [`href`](../attribute.html#href) attribute, the `<a>`
 * element creates a hyperlink to another page, file, or email address.
 * 
 * The content inside an `<a>` element should accurately describe where the link
 * goes, without relying on any surrounding text or context. For example, a
 * common _misuse_ is using link text link "here" or "read more." For screen readers
 * or users navigating using the keyboard, just having this text announced provides
 * no indication of where the link will take them. 
 * 
 * Common attributes include: [`download`](../attribute.html#download),
 * [`href`](../attribute.html#href), [`hreflang`](../attribute.html#hreflang),
 * [`ping`](../attribute.html#ping), [`referrerpolicy`](../attribute.html#referrerpolicy),
 * [`rel`](../attribute.html#rel), [`target`](../attribute.html#target), and 
 * [`type`](../attribute.html#type).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/a
 */
export function a(attrs, children) {
  return element("a", attrs, children);
}

/**
 * The `<abbr>` element makes it possible to provide an abbreviation or acronym
 * for a term in an accessible way. When paired with the [`title`](../attribute.html#title),
 * you can provide the full description of the term that users can reveal by 
 * hovering over the element or be announced by assistive technologies.
 * 
 * Common attributes include: [`title`](../attribute.html#title).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/abbr
 */
export function abbr(attrs, children) {
  return element("abbr", attrs, children);
}

/**
 * The `<b>` element represents text that should draw the users attention without
 * implying any added importance or emphasis. It is commonly used to highlight
 * keywords or product names. 
 * 
 * The `<b>` element is one of many elements that can be used to attach additional
 * semantics to a piece of text:
 * 
 * - `<cite>` for citing a reference or source.
 * - `<em>` for adding emphasis.
 * - `<i>` to indicate a different voice or mood.
 * - `<mark>` for highlighting text.
 * - `<strong>` to indicate greater importance.
 * - `<u>` for non-textual annotations.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/b
 */
export function b(attrs, children) {
  return element("b", attrs, children);
}

/**
 * You can use the `<bdi>` element to embed text that may have a different text
 * directionality than the surrounding content, such as embedding an Arabic
 * quotation within a paragraph of English text.
 * 
 * Common attributes include: [`dir`](../attribute.html#dir).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/bdi
 */
export function bdi(attrs, children) {
  return element("bdi", attrs, children);
}

/**
 * The `<bdo>` element allows you to override the content's directionality of
 * text, for example to write a paragraph of English text in reverse. 
 * 
 * Common attributes include: [`dir`](../attribute.html#dir).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/bdo
 */
export function bdo(attrs, children) {
  return element("bdo", attrs, children);
}

/**
 * The `<br>` element is used to insert a line break in a paragraph or block of
 * text for stylistic purposes. 
 * 
 * It is important *not* to use the `<br>` element to (visually) create separate
 * paragraphs of text as this greatly harms accessibility. You should only use
 * the `<br>` element where it is stylistically appropriate, such as in a poem
 * or when writing out an address.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/br
 */
export function br(attrs) {
  return element("br", attrs, $constants.empty_list);
}

/**
 * The `<cite>` element can be used to reference the title of a creative work,
 * such as a book, a film, or a blog post. It is commonly used in tandem with
 * the [`<blockquote>`](#blockquote) or [`<q>`](#q) elements to provide attribution.
 * 
 * The `<cite>` element is one of many elements that can be used to attach
 * additional semantics to a piece of text:
 * 
 * - `<b>` to draw additional attention.
 * - `<em>` for adding emphasis.
 * - `<i>` to indicate a different voice or mood.
 * - `<mark>` for highlighting text.
 * - `<strong>` to indicate greater importance.
 * - `<u>` for non-textual annotations.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/cite
 */
export function cite(attrs, children) {
  return element("cite", attrs, children);
}

/**
 * The `<code>` element is used to represent a fragment of computer code, such
 * as a function name or a variable, embedded in a larger block of text. 
 * 
 * To include larger snippets of code or entire files, you can wrap a `<code>`
 * element inside a [`<pre>`](#pre) element.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/code
 */
export function code(attrs, children) {
  return element("code", attrs, children);
}

/**
 * You can use the `<data>` element to provide a machine-readable value for a
 * piece of content, such as a product id or numerical value.
 * 
 * Note that when representing a date or time, the [`<time>`](#time) element must
 * be used instead.
 * 
 * Common attributes include: [`value`](../attribute.html#value).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/data
 */
export function data(attrs, children) {
  return element("data", attrs, children);
}

/**
 * The `<dfn>` element is used to indicate the term that is being defined in an
 * enclosing paragraph. You should use this when you're introducing a new term
 * with a definition.
 * 
 * Common attributes include: [`title`](../attribute.html#title).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/dfn
 */
export function dfn(attrs, children) {
  return element("dfn", attrs, children);
}

/**
 * The `<em>` element indicates stress or emphasis of the enclosed text. Browsers
 * will typically style `<em>` elements with italicised text, but it's important
 * _not_ to use `<em>` purely for styling purposes. A good rule of thumb is to
 * consider how the text would be read aloud
 * 
 * The `<em>` element is one of many elements that can be used to attach additional
 * semantics to a piece of text:
 * 
 * - `<b>` to draw additional attention.
 * - `<cite>` for citing a reference or source.
 * - `<i>` to indicate a different voice or mood.
 * - `<mark>` for highlighting text.
 * - `<strong>` to indicate greater importance.
 * - `<u>` for non-textual annotations.
 * 
 * `<em>` elements can be nested inside one another, communicating greater levels
 * of emphasis.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/em
 */
export function em(attrs, children) {
  return element("em", attrs, children);
}

/**
 * You can use the `<i>` element to represent a range of text that is distinct
 * from the surrounding text, such as prose in an alternative voice, internal
 * thoughts, idiomatic phrases from another language (such as _et cetera_), or
 * technical terms.
 * 
 * The `<i>` element is one of many elements that can be used to attach additional
 * semantics to a piece of text:
 * 
 * - `<b>` to draw additional attention.
 * - `<cite>` for citing a reference or source.
 * - `<em>` for adding emphasis.
 * - `<mark>` for highlighting text.
 * - `<strong>` to indicate greater importance.
 * - `<u>` for non-textual annotations.
 * 
 * By default browsers will style `<i>` elements with italicised text, and in
 * older HTML specifications the `<i>` element was used only for styling purposes.
 * In modern HTML, however, it's important to use this element when its _semantics_
 * are appropriate.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/i
 */
export function i(attrs, children) {
  return element("i", attrs, children);
}

/**
 * The `<kbd>` element represents user input, typically from a keyboard. Common
 * use cases include showing keyboard shortcuts or terminal commands.
 * 
 * `<kbd>` elements can be nested inside one another to indicate individual key
 * presses or units of input.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/kbd
 */
export function kbd(attrs, children) {
  return element("kbd", attrs, children);
}

/**
 * The `<mark>` element represents a fragment of text which is highlighted for
 * reference purposes. You can imagine this element functioning similar to using
 * a highlighter when taking notes or reading a document. The `<mark>` element
 * is one of many elements that can be used to attach additional semantics to
 * a piece of text:
 * 
 * - `<b>` to draw additional attention.
 * - `<cite>` for citing a reference or source.
 * - `<em>` for adding emphasis.
 * - `<i>` to indicate a different voice or mood.
 * - `<strong>` to indicate greater importance.
 * - `<u>` for non-textual annotations.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/mark
 */
export function mark(attrs, children) {
  return element("mark", attrs, children);
}

/**
 * The `<q>` element is the inline version of [`<blockquote>`](#blockquote) and
 * is used to embed a short inline quotation in the surrounding text.
 * 
 * Common attributes include: [`cite`](../attribute.html#cite).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/q
 */
export function q(attrs, children) {
  return element("q", attrs, children);
}

/**
 * The `<rp>` element is used in combination with the [`<ruby>`](#ruby) and
 * [`<rt>`](#rt) elements to render ruby annotations properly. You should use
 * the `<rp>` element to wrap [`<rt>`](#rt) annotations in parentheses.
 * 
 * The browser will correctly omit these parenthesis if it supports ruby annotations,
 * while providing a fallback for browsers that do not.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/rp
 */
export function rp(attrs, children) {
  return element("rp", attrs, children);
}

/**
 * You should use the `<rt>` element in combination with the [`<ruby>`](#ruby)
 * at [`<rp>`](#rp) elements to provide ruby annotations for East Asian typography,
 * for example by providing Japanese furigana or Chinese pinyin.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/rt
 */
export function rt(attrs, children) {
  return element("rt", attrs, children);
}

/**
 * The `<ruby>` element is used in combination with the [`<rt>`](#rt) and [`<rp>`](#rp)
 * elements to wrap East Asian typography with annotations such as Japanese
 * furigana or Chinese pinyin.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/ruby
 */
export function ruby(attrs, children) {
  return element("ruby", attrs, children);
}

/**
 * The `<s>` element represents text that is no longer accurate or relevant.
 * Browsers typically render this as strikethrough text.
 * 
 * To represent document edits you should use the [`<del>`](#del) and [`<ins>`](#ins)
 * elements instead.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/s
 */
export function s(attrs, children) {
  return element("s", attrs, children);
}

/**
 * The `<samp>` element is used to represent example or quoted output from a
 * computer program, such as the output of a command-line tool or a code
 * snippet.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/samp
 */
export function samp(attrs, children) {
  return element("samp", attrs, children);
}

/**
 * You can use the `<small>` element to represent small print like copyright
 * or legal notices.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/small
 */
export function small(attrs, children) {
  return element("small", attrs, children);
}

/**
 * The `<span>` element is a generic container for inline content that does not
 * have any intrinsic semantics. When you want to change the presentation of
 * some inline text and no semantic HTML element is appropriate, you can use a
 * `<span>` to wrap the content and apply CSS styles as appropriate.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/span
 */
export function span(attrs, children) {
  return element("span", attrs, children);
}

/**
 * You should use the `<strong>` element to convey importance or urgency. The
 * `<strong>` element is one of many elements that can be used to attach additional
 * semantics to a piece of text:
 * 
 * - `<b>` to draw additional attention.
 * - `<cite>` for citing a reference or source.
 * - `<em>` for adding emphasis.
 * - `<i>` to indicate a different voice or mood.
 * - `<mark>` for highlighting text.
 * - `<u>` for non-textual annotations.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/strong
 */
export function strong(attrs, children) {
  return element("strong", attrs, children);
}

/**
 * You can use the `<sub>` element to represent subscript text when marking up
 * footnotes, chemical formulas, or mathematical expressions.
 * 
 * This element should only be used for _typographic_ purposes: in cases where
 * subscript text is desired for purely presentation purposes, CSS should be used
 * instead.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/sub
 */
export function sub(attrs, children) {
  return element("sub", attrs, children);
}

/**
 * You can use the `<sup>` element to represent superscript text such as exponents
 * in mathematical expressions or ordinal numbers.
 * 
 * This element should only be used for _typographic_ purposes: in cases where
 * superscript text is desired for purely presentation purposes, CSS should be used
 * instead.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/sup
 */
export function sup(attrs, children) {
  return element("sup", attrs, children);
}

/**
 * The `<time>` element is used to provide a machine-readable date or time for
 * human-readable content such as a dates, times, or durations.
 * 
 * Common attributes include: [`datetime`](../attribute.html#datetime).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/time
 */
export function time(attrs, children) {
  return element("time", attrs, children);
}

/**
 * The `<u>` element is used to provide non-textual annotations such as labeling
 * a spelling mistake or providing a Chinese proper name mark. The `<u>` element
 * is one of many elements that can be used to attach additional semantics to
 * a piece of text:
 * 
 * - `<b>` to draw additional attention.
 * - `<cite>` for citing a reference or source.
 * - `<em>` for adding emphasis.
 * - `<i>` to indicate a different voice or mood.
 * - `<mark>` for highlighting text.
 * - `<strong>` to indicate greater importance.
 * 
 * While browsers typically render `<u>` elements with an underline, it is important
 * _not_ to use this element for presentation purposes. 
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/u
 */
export function u(attrs, children) {
  return element("u", attrs, children);
}

/**
 * You can use the `<var>` element to indicate the name of a variable when
 * referencing computer code or writing a mathematical expression.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/var
 */
export function var$(attrs, children) {
  return element("var", attrs, children);
}

/**
 * The `<wbr>` element hints to the browser where it may optionally break up a
 * word to improve line breaking. This is useful in cases where the line breaking
 * rules would otherwise prevent a line break at a desirable location.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/wbr
 */
export function wbr(attrs) {
  return element("wbr", attrs, $constants.empty_list);
}

/**
 * The `<area>` element defines a clickable area within a [`<map>`](#map) element.
 * 
 * Common attributes include: [`alt`](../attribute.html#alt), [`coords`](../attribute.html#coords), [`href`](../attribute.html#href),
 * [`download`](../attribute.html#download), [`href`](../attribute.html#href),
 * [`interestfor`](../attribute.html#interestfor), [`ping`](../attribute.html#ping),
 * [`referrerpolicy`](../attribute.html#referrerpolicy), [`rel`](../attribute.html#rel),
 * [`shape`](../attribute.html#shape), and [`target`](../attribute.html#target).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/area
 */
export function area(attrs) {
  return element("area", attrs, $constants.empty_list);
}

/**
 * You can use the `<audio>` element to embed sound and music content in a Web
 * page. When combined with the [`<source>`](#source) element, you can provide
 * multiple audio sources to handle browsers with different levels of support.
 * 
 * Common attributes include: [`autoplay`](../attribute.html#autoplay), 
 * [`controls`](../attribute.html#controls), [`controlslist`](../attribute.html#controlslist),
 * [`crossorigin`](../attribute.html#crossorigin), [`disableremoteplayback`](../attribute.html#disableremoteplayback),
 * [`loop`](../attribute.html#loop), [`preload`](../attribute.html#preload),
 * and [`src`](../attribute.html#src).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/audio
 */
export function audio(attrs, children) {
  return element("audio", attrs, children);
}

/**
 * You can use the `<img>` element to embed images in a Web page. You should
 * _always_ include the [`alt`](../attribute.html#alt) attribute to provide a
 * description of the image for screen readers and other assistive technologies.
 * If the image is purely decorative, it is still important to include the `alt`
 * attribute with an empty string.
 * 
 * Common attributes include: [`alt`](../attribute.html#alt), [`crossorigin`](../attribute.html#crossorigin),
 * [`decoding`](../attribute.html#decoding), [`elementtiming`](../attribute.html#elementtiming),
 * [`fetchpriority`](../attribute.html#fetchpriority), [`height`](../attribute.html#height),
 * [`ismap`](../attribute.html#ismap), [`loading`](../attribute.html#loading),
 * [`referrerpolicy`](../attribute.html#referrerpolicy), [`sizes`](../attribute.html#sizes),
 * [`src`](../attribute.html#src), [`srcset`](../attribute.html#srcset), and
 * [`width`](../attribute.html#width).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/img
 */
export function img(attrs) {
  return element("img", attrs, $constants.empty_list);
}

/**
 * The `<map>` element, used in conjunction with an [`<img>`](#img) and any number
 * of [`<area>`](#area) elements, defines multiple clickable regions on an image.
 * 
 * Common attributes include: [`name`](../attribute.html#name).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/map
 */
export function map(attrs, children) {
  return element("map", attrs, children);
}

/**
 * You can use one or more `<track>` elements as children of either the [`<audio>`](#audio)
 * or [`<video>`](#video) elements to provide timed subtitles or closed captions.
 * 
 * Captions should be marked up using the [WebVTT format](https://developer.mozilla.org/en-US/docs/Web/API/WebVTT_API).
 * 
 * Common attributes include: [`default`](../attribute.html#default), [`kind`](../attribute.html#kind),
 * [`label`](../attribute.html#label), [`src`](../attribute.html#src), and
 * [`srclang`](../attribute.html#srclang).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/track
 */
export function track(attrs) {
  return element("track", attrs, $constants.empty_list);
}

/**
 * You can use the `<video>` element to embed a video in a Web page.
 * 
 * Common attributes include: [`autoplay`](../attributes.html#autoplay), [`controls`](../attributes.html#controls),
 * [`controlslist`](../attributes.html#controlslist), [`crossorigin`](../attributes.html#crossorigin),
 * [`disablepictureinpicture`](../attributes.html#disablepictureinpicture),
 * [`disableremoteplayback`](../attributes.html#disableremoteplayback),
 * [`height`](../attributes.html#height), [`loading`](../attributes.html#loading),
 * [`eager`](../attributes.html#eager), [`lazy`](../attributes.html#lazy),
 * [`loop`](../attributes.html#loop), [`muted`](../attributes.html#muted),
 * [`playsinline`](../attributes.html#playsinline), [`poster`](../attributes.html#poster),
 * [`preload`](../attributes.html#preload), [`src`](../attributes.html#src), and
 * [`width`](../attributes.html#width).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Element/video
 */
export function video(attrs, children) {
  return element("video", attrs, children);
}

/**
 * The `<embed>` element is a general container for external (typically non-HTML)
 * content. In modern HTML, this element is typically superceded by more-specific
 * elements such as [`<image>`](#img) or [`<video>`](#video).
 *
 * Common attributes include: [`height`](../attributes.html#height),
 * [`src`](../attributes.html#src), [`type_`](../attributes.html#type_), and
 * [`width`](../attributes.html#width).
 *
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/embed
 */
export function embed(attrs) {
  return element("embed", attrs, $constants.empty_list);
}

/**
 * The `<iframe>` element can be used to embed another HTML document on the
 * current page. It is commonly used to embed widgets from other platforms
 * such as social media posts or video players without requiring JavaScript
 * libraries.
 *
 * Common attributes include: [`allow`](../attribute.html#allow),
 * [`allowfullscreen`](../attribute.html#allowfullscreen), [`height`](../attribute.html#height),
 * [`loading`](../attribute.html#loading), [`name`](../attribute.html#name),
 * [`sandbox`](../attribute.html#sandbox), [`src`](../attribute.html#src),
 * [`srcdoc`](../attribute.html#srcdoc), and [`width`](../attribute.html#width).
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/iframe
 */
export function iframe(attrs) {
  return element("iframe", attrs, $constants.empty_list);
}

/**
 * Like [`<embed>`](#embed), the `<object>` element describes an external resource
 * that the browser may embed on the page. In many cases this element is
 * superceded by more-specific elements such as [`<image>`](#img) or [`<iframe>`](#iframe),
 * but in some contexts it may be used to embed PDFs in browsers that support it.
 *
 * Common attributes include: [`data`](../attributes.html#data),
 * [`form`](../attributes.html#form), [`height`](../attributes.html#height),
 * [`name`](../attributes.html#name), [`type_`](../attributes.html#type_), and
 * [`width`](../attributes.html#width).
 *
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/object
 */
export function object(attrs) {
  return element("object", attrs, $constants.empty_list);
}

/**
 * The `<picture>` element contains zero or more [`<source>`](#source) elements
 * and one [`<img>`](#img) element. This lets you provide different images for
 * device screen sizes, or provide the same image in multiple formats for wider
 * browser support.
 * 
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/picture
 */
export function picture(attrs, children) {
  return element("picture", attrs, children);
}

/**
 *
 */
export function portal(attrs) {
  return element("portal", attrs, $constants.empty_list);
}

/**
 * The `<source>` element specifies one or more media resources for a
 * [`<picture>`](#picture), [`<audio>`](#audio), or [`<video>`](#video) element.
 * Because the browser automatically chooses the first source it supports, multiple
 * `<source>` elements can be used to link to more-modern file formats while
 * providing graceful fallback options for older browsers.
 *
 * Common attributes include: [`height`](../attributes.html#height),
 * [`media`](../attributes.html#media), [`sizes`](../attributes.html#sizes),
 * [`src`](../attributes.html#src), [`srcset`](../attributes.html#srcset),
 * [`type_`](../attributes.html#type_), and [`width`](../attributes.html#width).
 *
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/source
 */
export function source(attrs) {
  return element("source", attrs, $constants.empty_list);
}

/**
 *
 */
export function math(attrs, children) {
  return namespaced(
    "http://www.w3.org/1998/Math/MathML",
    "math",
    attrs,
    children,
  );
}

/**
 *
 */
export function svg(attrs, children) {
  return namespaced("http://www.w3.org/2000/svg", "svg", attrs, children);
}

/**
 *
 */
export function canvas(attrs) {
  return element("canvas", attrs, $constants.empty_list);
}

/**
 *
 */
export function noscript(attrs, children) {
  return element("noscript", attrs, children);
}

/**
 *
 */
export function script(attrs, js) {
  return $element.unsafe_raw_html("", "script", attrs, js);
}

/**
 *
 */
export function del(attrs, children) {
  return $element.element("del", attrs, children);
}

/**
 *
 */
export function ins(attrs, children) {
  return $element.element("ins", attrs, children);
}

/**
 *
 */
export function caption(attrs, children) {
  return $element.element("caption", attrs, children);
}

/**
 *
 */
export function col(attrs) {
  return $element.element("col", attrs, $constants.empty_list);
}

/**
 *
 */
export function colgroup(attrs, children) {
  return $element.element("colgroup", attrs, children);
}

/**
 *
 */
export function table(attrs, children) {
  return $element.element("table", attrs, children);
}

/**
 *
 */
export function tbody(attrs, children) {
  return $element.element("tbody", attrs, children);
}

/**
 *
 */
export function td(attrs, children) {
  return $element.element("td", attrs, children);
}

/**
 *
 */
export function tfoot(attrs, children) {
  return $element.element("tfoot", attrs, children);
}

/**
 *
 */
export function th(attrs, children) {
  return $element.element("th", attrs, children);
}

/**
 *
 */
export function thead(attrs, children) {
  return $element.element("thead", attrs, children);
}

/**
 *
 */
export function tr(attrs, children) {
  return $element.element("tr", attrs, children);
}

/**
 *
 */
export function button(attrs, children) {
  return $element.element("button", attrs, children);
}

/**
 *
 */
export function datalist(attrs, children) {
  return $element.element("datalist", attrs, children);
}

/**
 *
 */
export function fieldset(attrs, children) {
  return $element.element("fieldset", attrs, children);
}

/**
 *
 */
export function form(attrs, children) {
  return $element.element("form", attrs, children);
}

/**
 *
 */
export function input(attrs) {
  return $element.element("input", attrs, $constants.empty_list);
}

/**
 *
 */
export function label(attrs, children) {
  return $element.element("label", attrs, children);
}

/**
 *
 */
export function legend(attrs, children) {
  return $element.element("legend", attrs, children);
}

/**
 *
 */
export function meter(attrs, children) {
  return $element.element("meter", attrs, children);
}

/**
 *
 */
export function optgroup(attrs, children) {
  return $element.element("optgroup", attrs, children);
}

/**
 *
 */
export function option(attrs, label) {
  return $element.element(
    "option",
    attrs,
    listPrepend($element.text(label), $List$Empty$const),
  );
}

/**
 *
 */
export function output(attrs, children) {
  return $element.element("output", attrs, children);
}

/**
 *
 */
export function progress(attrs, children) {
  return $element.element("progress", attrs, children);
}

/**
 *
 */
export function select(attrs, children) {
  return $element.element("select", attrs, children);
}

/**
 *
 */
export function textarea(attrs, content) {
  return $element.element(
    "textarea",
    listPrepend($attribute.property("value", $json.string(content)), attrs),
    listPrepend($element.text(content), $List$Empty$const),
  );
}

/**
 * The `<details>` element, also known as a "disclosure", provides a control to
 * show or hide additional content. It should contain a [`<summary>`](#summary)
 * element as its first child which is always visible and serves as the accessible
 * description of the content that will be revealed.
 *
 * Common attributes include: [`open`](../attributes.html#open).
 *
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/details
 */
export function details(attrs, children) {
  return $element.element("details", attrs, children);
}

/**
 * The `<dialog>` element is a container for content that sits above the document,
 * such as modals, inspectors, or control panels. For modals, the dialog must be
 * opened _imperatively_ by calling the `showModal()` method instead of relying
 * on the `open` attribute.
 *
 * Common attributes include: [`closedby`](../attributes.html#closedby) and
 * [`open`](../attributes.html#open).
 *
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/dialog
 */
export function dialog(attrs, children) {
  return $element.element("dialog", attrs, children);
}

/**
 * The `<summary>` element provides the interactive toggle for a [`<details>`](#details)
 * element. This element is used as the accessible description of a [`<details>`](#details)
 * element so it's important that its content describes or summarises whatever 
 * the `<details>` element contains.
 *
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/summary
 */
export function summary(attrs, children) {
  return $element.element("summary", attrs, children);
}

/**
 * The `<slot>` element acts as a placeholder or hole inside a shadow DOM tree.
 * Slots are how content is passed into a custom element or a Lustre component.
 * By giving the slot a name, a custom element can specify multiple holes for
 * content to be slotted into.
 *
 * The children rendered inside a `<slot>` element are used as fallback content
 * when no content has been assigned to the slot by a parent element.
 * 
 * Common attributes include: [`name`](../attributes.html#name).
 *
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/slot
 */
export function slot(attrs, fallback) {
  return $element.element("slot", attrs, fallback);
}

/**
 * The `<template>` element holds HTML that is not immediately rendered, and 
 * instead can be cloned by JavaScript or used when server-rendering a custom
 * element.
 *
 * Common attributes include: [`shadowrootmode`](../attributes.html#shadowrootmode),
 * [`shadowrootclonable`](../attributes.html#shadowrootclonable),
 * [`shadowrootdelegatesfocus`](../attributes.html#shadowrootdelegatesfocus), and
 * [`shadowrootserializable`](../attributes.html#shadowrootserializable).
 *
 * See also: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/template
 */
export function template(attrs, children) {
  return $element.element("template", attrs, children);
}
