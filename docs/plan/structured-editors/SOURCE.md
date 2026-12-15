# making a structured code editor extension is VS Codium?

*Created: 12/13/2026, 11:39:45 PM*

---

**You**

making a structured code editor extension is VS Codium?

---

**Assistant**

**No — VSCodium ("VS Codium") isn't a tool for *making* extensions; it's a telemetry-free binary of VS Code that *runs* them.**

You build structured code-editor extensions using the **Visual Studio Code Extension API** (Node.js/TypeScript), not with a VSCodium-specific toolkit. Key points:

- **Development:** You create the extension in any editor (VS Code, VSCodium, etc.) using the standard VS Code Extension API, `package.json` manifest, contribution points, and activation events. [^1]
- **Compatibility:** Because VSCodium shares the same underlying VS Code architecture, most VS Code extensions load and run in VSCodium without modification. [^2]
- **Marketplace caveat:** VSCodium installs extensions from **Open VSX** (open-vsx.org), not the Microsoft marketplace, so proprietary/Microsoft-only extensions may be unavailable. [^3] [^4]
- **Custom editors:** If your "structured editor" needs a bespoke UI (e.g., a tree or canvas alongside code), you use the **Custom Editor API** (`customEditors` contribution point) in the standard extension. [^5]

In short: write a normal VS Code extension with the Extension API, publish to Open VSX, and it will work in VSCodium.

**References**

[^1]: [Extension Anatomy | Visual Studio Code Extension
API](https://code.visualstudio.com/api/get-started/extension-anatomy/) (35%)
[^2]: [CodiumAI vs Codium (Open Source): They Are NOT the Same - DEV Community](https://dev.to/rahulxsingh/codiumai-vs-codium-open-source-they-are-not-the-same-1b9e) (8%)
[^3]: [GitHub - VSCodium/vscodium: binary releases of VS Code without MS ...](https://github.com/VSCodium/vscodium) (12%)
[^4]: [vscodium/docs/extensions.md at master - GitHub](https://github.com/VSCodium/vscodium/blob/master/docs/extensions.md) (21%)
[^5]: [Custom Editor API | Visual Studio Code Extension API](https://code.visualstudio.com/api/extension-guides/custom-editors) (24%)

---

**You**

I am working on EYG-lang, which has a TUI for structured editing of an EYG expression/file. I want to develop a more fully-functional IDE, and I'm interested in knowing whether there are any projects out there that build a structured syntax tree editor for a prog lang.

---

**Assistant**

Yes — this is an entire (small but dedicated) field, and you're already in its census: **Eyg** is listed in [`awesome-structure-editors`](https://github.com/yairchu/awesome-structure-editors) as a "minimal language to enable exploration of alternative editing methods" (Gleam, 248★) [^1]. That list is the single best entry point — ~40 live projects plus a graveyard of ~18 concluded ones, and the maintainer's own foreword is a warning: "this problem appears to be either difficult, or impossible" [^1].

Below are the projects most worth stealing ideas from, grouped by the design axis that matters most for an IDE.

## 1. Language-and-editor co-designed (closest to EYG)

| Project | Model | Why it matters to you |
|---|---|---|
| [Lamdu](https://www.lamdu.org/) | Haskell, live programming, "text-like UI" but tree-native | The most complete example of a *typed* tree editor with a novel UX for type errors [^1] [^2] |
| [Hazel](https://hazel.org/) | Reason/OCaml, typed holes | Every edit state is a syntax tree with holes, so no malformed states exist [^3]; grounded in the Hazelnut calculus [^4] |
| [tylr](https://github.com/hazelgrove/tylr) | Tiny tile-based editor | The best answer to "structure editors feel alien": token-level editing that can always be re-parsed [^5] |
| [Fructure](https://fructure-editor.tumblr.com/) | Racket projectional workbench | Keyboard-driven, "Racket-as-a-game" interaction design [^1] |
| [Pantograph](https://github.com/jeprinz/pantograph) | PureScript, typed | Invents **tree selection** (selection between two subtrees = a one-hole context) — the missing primitive for refactoring-scale edits [^6] |
| [Enso](https://enso.org/) | Scala/Rust, commercial | Hybrid visual+textual, dual-representation done at scale [^1] |

## 2. Generic editors over *existing* languages (if you ever want to edit text files)

- **[Sapling](https://github.com/kneasle/sapling)** (Rust) — Vim-style modal editing where every keystroke is an AST action; explicitly general-purpose via grammars [^7] [^8].
- **[tree-edit](https://github.com/ethan-leba/tree-edit)** (Emacs) — language-agnostic structural editing over tree-sitter [^9] [^10].
- **[Cursorless](https://www.cursorless.org/)** — spoken structural editing, 1.2k★, in production use [^1].
- **[Tofu](https://github.com/Gregoor/tofu)** — a **VS Code extension** for structured editing of JS/TS [^1]. Relevant to your previous question: this is the "embed a structured editor inside VS Code" pattern.
- **[SplootCode](https://splootcode.io/)** (TypeScript, browser) — beginner-oriented Python structural editor [^1]; **[Forest](https://github.com/tehwalris/forest)** — a TS prototype tree editor [^1].

## 3. Language workbenches (editor generated from a language definition)

- **JetBrains MPS** — the reference implementation of projectional editing; every AST node type gets an *editor* built from **cells** (constant / collection / property / child), and cells double as view *and* controller [^11] [^12]. This "editor per concept, composed hierarchically" architecture is probably the most directly copyable design for a full IDE.
- **Freon / ProjectIt** — web-based projectional workbench in TypeScript [^1]; **ProjecturEd** — general-purpose projectional editor in Common Lisp [^1].
- **Sandblocks** — generates a structured editor from *any* grammar with no manual annotation, reconciling arbitrary syntax trees; their user study found users 21% (JS), 34% (Clojure), 95% (regex) slower than with a text editor [^13]. That number is the honest baseline to beat.

## 4. Theory you'll want before designing the IDE layer

- **Hazelnut** — bidirectionally typed structure editor calculus with holes and a cursor: the formal story for "what does an incomplete program mean while you edit it" [^4] [^3].
- **tylr's three strata** — *terms* (AST) → *tiles* (delimiter groups) → *shards* (tokens), with a **grouter** (reassembly) and a **backpack** (structure-aware clipboard). This decomposition is the cleanest separation of concerns I've seen for "text-like feel, tree-guaranteed validity" [^14].
- **Gradual structure editing with obligations** ("teen tylr") — how to let users be temporarily wrong without breaking the invariant [^15].

## 5. Cautionary data points

- **Unison** started as a projectional editor and pivoted: code is a database projected to text files edited in your normal editor [^1].
- **Darklang Classic** had a structural editor from 2017 and "transitioned to text-based editing" in 2024 [^1].
- **Prune** (Facebook, 2015) concluded programmers "don't spend that much time manipulating programs compared to all the other things they do" [^1].
- **Roc** has a structural editor demoed but unreleased [^1].

## Two concrete engineering notes for an EYG IDE

**Multi-file/workspace editing is the known hard part — and it's literally your roadmap item.** EYG's own news says the structural editor is "very effective at moving through one package/module," and that the large-program editor's design questions are resolved, with only polish left before open-sourcing [^16]. Fructure and MPS are the two best references for namespace/module-level projectional navigation.

**Parse-in vs. construct-in.** Sapling's README is a candid list of what breaks when you must open *arbitrary* files: you need an error-correcting parser, plus comment preservation and AST→text rendering, which tree-sitter grammars don't give you [^8]. EYG, being tree-native like MPS, sidesteps parsing entirely — but the moment the IDE touches external files or imports, that problem arrives.

If you want three repos to read this week: **tylr** (interaction model), **MPS** (cell-based editor architecture), **Pantograph** (tree selection for large refactors). And add EYG's IDE work to the awesome-list issue tracker when it lands — that list is where your future collaborators look.

**References**

[^1]: [GitHub - yairchu/awesome-structure-editors: A list of projectional and structural editors · GitHub](https://github.com/yairchu/awesome-structure-editors) (13%)
[^2]: [Lamdu](https://www.lamdu.org/) (3%)
[^3]: [Toward Semantic Foundations for Program Editors](https://arxiv.org/html/1703.08694v1) (10%)
[^4]: [Hazelnut: A Bidirectionally Typed Structure Editor Calculus](https://arxiv.org/pdf/1607.04180) (0%)
[^5]: [GitHub - hazelgrove/tylr: a tiny tile-based editor · GitHub](https://github.com/hazelgrove/tylr) (2%)
[^6]: [jeprinz/pantograph](https://github.com/jeprinz/pantograph) (6%)
[^7]: [GitHub - kneasle/sapling: A highly experimental vi-inspired editor where you edit code, not text. · GitHub](https://github.com/kneasle/sapling) (2%)
[^8]: [sapling/README.md at master · kneasle/sapling · GitHub](https://github.com/kneasle/sapling/blob/master/README.md) (17%)
[^9]: [GitHub - ethan-leba/tree-edit: 🌲 Structural editing in Emacs for any™ language! · GitHub](https://github.com/ethan-leba/tree-edit) (1%)
[^10]: [2021 - talks - Tree-edit: Structural editing for Java, Python, C, and beyond](https://emacsconf.org/2021/talks/structural/) (1%)
[^11]: [Editor | MPS Documentation](https://www.jetbrains.com/help/mps/editor.html) (15%)
[^12]: [How Does MPS Work? - Concepts](https://www.jetbrains.com/mps/concepts/) (1%)
[^13]: [Structured Editing for All: Deriving Usable Structured Editors from ...](https://dl.acm.org/doi/fullHtml/10.1145/3544548.3580785) (8%)
[^14]: [tylr: A Tiny Tile-Based Structure Editor](https://hazel.org/papers/tiny-tylr-tyde2022.pdf) (15%)
[^15]: [Gradual Structure Editing with Obligations - hazel.org](https://hazel.org/papers/teen-tylr-vlhcc2023.pdf) (3%)
[^16]: [EYG news: A year of EYG development and proper open source](https://eyg.run/news/editions/6) (3%)

---

**You**

What are the greatest challenges of designing and implementing a structured editor like EYG has? And what types of paradigms should I be considering? What is EYG's implementation doing right, and what is it doing wrong?
And can I build a structured editor that is a plugin for VS Code/Codium, Emacs, or Neovim?

---

**Assistant**

## 1. The challenges, in the order they'll bite you

### A. Representation: the view is not the tree

This is *the* structural-editor problem, and EYG has the canonical war story. The tree order and the screen order diverge — `user.name` is `Apply(Select("name"), Variable("user"))`, so moving "left" from `user` goes to `name`, and another left jumps to the `let` binding [^1]. Any sugar (records, case branches, pipelines, string interpolation) creates a second, invisible grammar that navigation must respect.

The sub-problems that follow:

- **You need two trees.** The IR the interpreter/typechecker wants and the tree the editor wants are different shapes. EYG's first AST tried to be both, and "ground to a halt under its complexity" [^1]. The fix is a projection layer (`Editable` / `Projection` zipper / `Frame`) that exists only for presentation [^1].
- **Incomplete states.** Structural editors must represent "program being written" — EYG's `Vacant` hole (shown as `?`) is a first-class node with a comment slot [^2] [^a4b30e#117].
- **Non-tree payload.** Comments, blank lines, formatting, and the user's attachment to their layout have nowhere to live in a minimal AST. EYG dodges this by having almost no formatting (§2), but you will hit it the moment `.eyg` text and `.eyg.json` IR must round-trip [^3].
- **Structural diff and merge.** EYG's roadmap admits "there is currently no way to see diffs between two EYG expressions" and calls it "a quality of life improvement that will become more important as programs grow" [^4]. This is not QoL — it's the gate on code review, VCS, and collaborating with anyone.
- **Value rendering.** Uniform printing with truncation is already a known pain [^4].

### B. Interaction: the editor is an invisible instrument

Keyboard-only structural editing has no affordance. EYG's author is blunt: which key does what "is not discoverable from looking at the UI element… a user is required to consult a cheatsheet… This friction makes getting started very challenging" [^1]. He then added icons and menus for every transform, working with mouse, touch, and TV remote [^1]. That is a strong verdict: **modal key bindings alone do not scale to a general audience.**

Related hard problems:

- **Key budget.** EYG has more actions than keys, so some actions are only reachable by clicking [^a4b30e#346].
- **The cursor model.** Zipper path vs. point selection vs. tree selection. Hiding the tree while navigating in text order "led to too many inconsistencies… places that typing certain characters would do nothing" [^1]. Choose deliberately, and *specify* it — EYG is only now proposing property tests for navigation invariants ("left then right returns to the same node") [^4], after three generations of rewrites.
- **Structural clipboard.** Paste is context-sensitive: pasting a subtree with free variables into a new scope is a type error, not a no-op.
- **Undo granularity** across transformations, and **selections/multi-cursor** over nodes.

### C. Engineering: pure core, effectful shells

The editor logic must be a pure state machine (EYG's Lustre `update` function is exactly this [^1]) so it can be rendered by a browser, a TUI, or a webview. The moment you intercept raw key/selection events you leave your language and write FFI: implementing the cursor-centric editor meant dropping into JavaScript's Selection/Range APIs and produced "a lot of foreign function interface code" [^1]. Portability across hosts is therefore an architectural requirement, not a nice-to-have.

Then: performance on large trees, workspace/module resolution, incremental typechecking, and integration with host tooling (LSP, git, debuggers) that assumes text.

### D. Ecosystem: the graveyard is the real challenge

As noted earlier in this thread, Unison pivoted away, Darklang Classic abandoned its structural editor, Prune concluded the payoff was small, and Sandblocks measured users 21–95% *slower* than with a text editor. EYG's own pragmatic retreat is visible: a full text syntax is now documented and `eyg run` accepts `.eyg` and `.eyg.json` identically, with "both approaches supported from now on" [^3]. Read that as evidence that a structural editor is a *complement* to text, not a replacement.

---

## 2. Paradigms worth considering

| Paradigm | Core bet | Reference | Cost to you |
|---|---|---|---|
| **Projectional / cells** | Each node type has a hand-built editor composed of cells | MPS | High upfront, best scaling to many constructs |
| **Core IR + projection layer** | Minimal tree; a richer view tree with sugar, navigation in screen order | **EYG v3** [^1], Lamdu | Medium; you must maintain two trees |
| **Tile-based hybrid** | Terms → tiles (delimiter groups) → shards; regroup after each edit | tylr | Low alienation, hard regrouping logic |
| **Typed holes / gradual structure** | Every intermediate state is a legal term with holes | Hazel/Hazelnut | Requires bidirectional typechecking |
| **Structural text editing** | Real text buffer; commands operate on AST/tree-sitter nodes | tree-edit, symex, Sapling, Cursorless | Cheapest; inherits parse fragility |
| **Grammar-generated editor** | Derive the editor from the grammar, no annotation | Sandblocks, Freon | Great for many languages, weakest UX |
| **Live/notebook coupling** | Editor and running system are the same surface | EYG's shell + type-safe reload [^5], Enso | Very high; needs effect story |
| **Modality spectrum** | Keys for experts, icons/menus for discovery, same event stream | EYG's current iteration [^1] | Low cost, high payoff |

The combination I'd argue for EYG: **core IR + projection + hole-based gradual editing + a modality spectrum**, i.e. exactly what EYG converged on, plus the property-tested navigation model it hasn't shipped yet.

---

## 3. EYG's implementation: scorecard

### Doing right

- **The IR is the public interface, not text.** "There is 'no syntax' for the EYG language," so tools "do not have to reimplement parsing before they can work with programs at a structural level" [^6]. This is the single most important decision for a plugin strategy (§4).
- **Radically minimal core AST.** Only `Lambda`, `Apply`, `Let` have children, so the `step` function is eleven lines, paths are `List(Int)`, and new variants never change tree addressing [^1]. This is what makes multiple front-ends cheap.
- **A separate editing representation with a zipper.** Navigation is by whole AST node but always in on-screen direction [^1]. Right call; most projects conflate the two trees and die of it.
- **Command palette / per-node action menu showing context**, e.g. listing variables in scope when creating one [^1] — the best low-cost discoverability trick in the space.
- **Modality spectrum**: keys *and* icons *and* touch, one `update` path [^1] [^1]. It runs on a phone and a TV [^1].
- **Editor = shell.** Running code and type-safe hot reload in the same surface [^5], sharing the effect harness with the overlay tool [^7]. That's a genuine differentiator versus "an IDE that only edits".
- **Feedback-first prioritisation**: roadmap explicitly says priorities reorder to increase feedback [^dcba96#12].

### Doing wrong (or paying for shortcuts)

| Issue | Evidence | Consequence |
|---|---|---|
| **Three rewrites; each previous one "ground to a halt"** | [^1] [^1] | No specified navigation model early; invariants only now being property-tested [^4] |
| **Structural-only was a barrier, not a feature** | Text syntax documented + "both approaches supported" [^3] | The editor couldn't be the only door |
| **Single-file scope for years** | "very effective at moving through one package/module"; workspace editor still in progress [^8] [^9] | The hard part (workspace) is deferred, not solved |
| **Editor and shell conflated** | Current editor "is also a shell… optimised for small programs"; the large editor deliberately won't run effectful code [^4] | Two products in one codebase; unclear which wins |
| **No structural diff** | [^4] | Blocks review, git workflow, pair work — arguably the top missing feature |
| **Host I/O is copy/paste** | Roadmap explicitly wants save/load from disk instead [^dcba96#74] | Not usable as a daily driver |
| **Browser-centric platform** | Directory sync "only available in Chrome" [^9]; web is Gleam/Lustre, the TUI was Go [^1] | Two rendering front-ends, drift, no native parity |
| **Actions exceed the key budget** | [^a4b30e#346] | Some transforms mouse-only; blocks TUI parity |
| **Uniform value printing** | [^4] | Poor debugging ergonomics at scale |

---

## 4. Can you build this as a host-editor plugin?

Yes — but the three hosts have **very different ceilings**. Rough ranking: VS Code/Codium (highest, full custom UI) → Emacs (highest freedom, lowest framework support) → Neovim (structurally blocked from true projectional editing).

| Host | Can you do a *true* structural editor? | Mechanism | Limits |
|---|---|---|---|
| **VS Code / VSCodium** | **Yes** — a real projectional UI | `customEditors` contribution point + webview; the provider can hook undo/redo, save, and file events [^10] [^11] | Extensions "have no access to the DOM of VS Code UI" [^12]; you render everything yourself; host features (LSP, outline, breadcrumbs) want *text*, so you need a shadow text projection or `FileSystemProvider`. Diff support now exists via `resolveCustomEditorSideBySideDiff` [^13] — useful for structural diffs |
| **Emacs** | **Yes, with work** — you can own the buffer display | Overlays, `read-only` buffers, `cursor-sensor`, `window-text-pixel-size`, child frames, SVG; built-in tree-sitter for parse-based commands | No stable plug-in ABI for "replace the editor" — you're a major mode plus a lot of elisp. Precedents are *structural-over-text* (tree-edit, symex, paredit), not projectional |
| **Neovim** | **No, not natively** | extmarks/namespaces, virtual text, conceals, folds, virtual lines [^14] [^15]; tree-sitter for AST-aware commands | The tree→text direction is one-way: Neovim's own structural-editing issue states "we don't have a way to edit the tree itself, and dump the new text generated from there," and it needs partially-complete nodes to do so [^16]. There's also no API to construct tree-sitter nodes/trees for a synthetic AST [^17] [^18]. True projectional would mean hosting your own TUI in `:terminal` — losing buffer integration |

### The architecture that gets you all three

1. **Core model = pure library** over the IR: selection, transform, undo, projection. No I/O. EYG already has this shape via `Editable`/`Projection` and an Elm-style `update` — keep it, and make it the *only* implementation [^1] [^1].
2. **Two file types, two experiences**: `.eyg.json` (IR, opened by the custom editor — no parser needed, matching EYG's "no syntax" stance [^6]) and `.eyg` (text, for host-editor plugins, LSP, git diffs). EYG already runs both [^3]; lean into it rather than picking a winner.
3. **An LSP for everything else.** Define custom requests (`eyg/selectParent`, `eyg/wrap`, `eyg/expand`, `eyg/replaceHole`) so Emacs and Neovim get structural motion and refactoring with **inlay hints and extmarks only**, no bespoke renderer. Text-first, tree-backed — the Sapling/tree-edit paradigm.
4. **VS Code custom editor as the flagship.** Compile the Gleam/Lustre UI to JS and host it in a webview; you get the icon/key spectrum and a real projectional surface, plus diff support for the structural diff missing from EYG's roadmap [^4] [^13].
5. **Neovim/Emacs as "structured text" shells, not projectional ones.** Accept the lower ceiling; ship AST-aware motions, hole navigation, inline diagnostics, and structural clipboard via LSP. If demand exists, ship a `:terminal`-hosted TUI as an escape hatch — which is literally the EYG TUI you already have.

### The three things I'd fix first, in order

1. **Write the navigation spec and property-test it** before adding features [^4]. Every EYG rewrite traced back to an unspecified cursor model.
2. **Build structural diff + a text projection.** Without diff, no review workflow, no adoption, and the large-program editor stays a demo.
3. **Add a text-file round-trip with a lossless concrete syntax** (comments/formatting need a home — `Vacant`'s comment slot is a hint at the shape). This single feature converts "structured editor or text" into "structured editor *and* text," which is where VS Code, Emacs, and Neovim all become viable hosts rather than compromises.

**References**

[^1]: [The evolution of a structural code editor](https://crowdhailer.me/2025-01-02/the-evolution-of-a-structural-code-editor/) (52%)
[^2]: [EYG Syntax Guide - eyg.run](https://eyg.run/guides/eyg-syntax-guide) (2%)
[^3]: [EYG news: An unreasonably practical update for EYG.](https://eyg.run/news/editions/8) (4%)
[^4]: [Development roadmap for EYG language GitHub Discord GitHub GitHub GitHub](https://eyg.run/roadmap) (12%)
[^5]: [EYG news: Code reloading, structured editor and some reflections](https://eyg.run/news/editions/3) (1%)
[^6]: [eyg-lang/spec at main · CrowdHailer/eyg-lang · GitHub](https://github.com/CrowdHailer/eyg-lang/tree/main/spec) (4%)
[^7]: [EYG news: Strong foundations, a blog post and a conference talk.](https://eyg.run/news/editions/10) (1%)
[^8]: [EYG news: A year of EYG development and proper open source](https://eyg.run/news/editions/6) (3%)
[^9]: [EYG news: An interpreter, a compiler, a REPL or your own runtime.](https://eyg.run/news/editions/7) (2%)
[^10]: [Custom Editor API | Visual Studio Code Extension API](https://code.visualstudio.com/api/extension-guides/custom-editors) (1%)
[^11]: [Webview API | Visual Studio Code Extension API](https://code.visualstudio.com/api/extension-guides/webview) (1%)
[^12]: [Extension Capabilities Overview | Visual Studio Code Extension API](https://code.visualstudio.com/api/extension-capabilities/overview) (1%)
[^13]: [Visual Studio Code 1.120](https://code.visualstudio.com/updates/v1_120) (1%)
[^14]: [Nvim API - Neovim docs](https://neovim.io/doc/user/api/) (1%)
[^15]: [Neovim News #11 - The Christmas Issue - Neovim](https://neovim.io/news/2021/07/) (1%)
[^16]: [Structural Editing : Tracking Issue](https://github.com/neovim/neovim/issues/12842) (5%)
[^17]: [Treesitter features for non existent (anonymous) grammar/static AST](https://github.com/neovim/neovim/issues/35907) (5%)
[^18]: [Simulate treesitter manually (in an arbitrary buffer region) · neovim/neovim · Discussion #35855 · GitHub](https://github.com/neovim/neovim/discussions/35855) (5%)

---

**You**

Would the target of the structural editor I make be EYG surface language, or EYG-IR? The EYG surface language has its own syntax/semantics/type-checking. Would a structural editor replace all those aspects?

---

**Assistant**

## Short answer

**Target the IR as your document format, and a projection over it as your editing model. Do not target the surface language — and don't target raw IR either.**

And a correction to the premise, because it changes the whole answer: **EYG's surface language does not have its own semantics or its own type checker.** The repository describes `gleam_parser` as "Parser for a curly braces syntax for **EYG IR**" [^1], and the author states the semantics "are identical regardless of the approach used" [^2]. Type inference is a separate Gleam library that consumes IR expressions, and "running this type checker is optional" [^3]. So EYG has one language with three representations, not two languages.

---

## 1. The three layers EYG actually has

| Layer | Package | Role | Is it canonical? |
|---|---|---|---|
| **IR** | `gleam_ir` | Minimal tree; the stable public interface; content-addressed via CIDs | **Yes** — for identity, storage, sharing, hashing |
| **Editable** | `morph` | "User friendly representation of program ASTs… introduces multi argument functions, patterns and other constructs" [^4] | **Yes** — for editing |
| **Projection** | `morph` | "Inverted view of program focusing on a specific node and its surrounding context" [^4] | Ephemeral (cursor state) |
| **Text** | `gleam_parser` | A concrete syntax that parses *to* IR [^1] | No — one rendering among many |

That is already the right architecture. The mistake would be to collapse it: put the editor on IR and users stare at `extend`/`select` chains; put the editor on text and you've built a text editor with extra steps.

---

## 2. "Does a structural editor replace syntax / semantics / type checking?" — three separate answers

| Aspect | Replaced? | Why |
|---|---|---|
| **Lexer + parser** | **Yes, on the editing path only** | No text is accepted, so "no lexer or parser" exists and fault-tolerant parsing is "entirely circumvented" [^5]. You still need `gleam_parser` for `.eyg` interop, `import`, and anything a human writes in another editor [^6] |
| **Syntax errors** | **Yes** | That's the whole point: the editor "does not accept invalid or arbitrary input" [^5]. Note this deletes a *class of error*, not a *layer* — the grammar still exists, it's just enforced by construction |
| **Semantics** | **No** | Evaluation is defined by IR. A structural editor that invents its own semantics has forked the language |
| **Type checking** | **No** | `gleam_analysis` is optional and operates on IR [^3]. You *consume* it; you don't subsume it |
| **Name resolution / effects** | **No** | Module and package resolution, effect typing, and `import` path resolution are separate concerns the editor must delegate |

What the editor *does* change about type checking is **timing and granularity**, and this is the actual payoff: because the program is always valid, the checker can run on every keystroke and attach required types to holes — the test suite literally has snapshots named `shows_required_types_in_vacant_position` and `variable_selection_uses_resolved_types` [^1]. Your IDE's type story is "continuous inference over IR, projected onto nodes," not "a new type checker."

---

## 3. What the surface language *does* give you that IR doesn't

This is the real content of the surface layer, and it's exactly what your projection must render:

- **Multi-argument lambdas** — `(x, y) -> { x }` is sugar for nested curried single-arg functions [^6]; IR has only unary `f` nodes.
- **Blocks** — successive `let` lines, versus `let` in expression position taking "two expressions: the value and the continuation" [^6]. Screen order ≠ tree order, the classic projection problem.
- **Record literals, spreads, shorthands** — `{name: "Alice"}`, `{age: 31, ..person}`, `{name}` [^6], versus `extend`/`select`/`overwrite`/`empty` chains.
- **Record destructuring in `let` and in parameters** — `let {name, age} = person` [^6], which desugars into a chain of selects.
- **`match`** — both subject form and function form [^6], versus `case`/`nocases`/`tag`.
- **Lists** `[1, 2, 3]` and spread, versus `cons`/`tail`/`empty`.
- **`import`** with path resolution relative to the source file [^6].
- **Comments**, which are "ignored by the parser" [^6].

`morph`'s `Editable` exists precisely to reintroduce the bolded ones for editing [^4]. So the answer to "surface or IR" is: **the human-facing projection should look like the surface language; the document should be IR.** Those are compatible, and EYG has already built the middle layer that makes them compatible.

---

## 4. Why text cannot be your canonical form

Three concrete findings, in increasing order of severity:

1. **Comments are dropped** by the parser [^6]. Any editor that round-trips through text loses them.
2. **`vacant` is ambiguous in text.** The syntax guide says the `todo` keyword "represents a vacant node" [^6], then 370 lines later says it "has no textual syntax but appears in the IR" [^6]. That contradiction is a live bug in the spec of the surface layer — and it's exactly the node your editor needs most.
3. **`Vacant` carries a comment field in IR** (`{"0": "z", "c": string}`) [^7]. So the hole's documentation lives in the IR and has nowhere to go in text.

Conclusion: if you make `.eyg` text your editor's document, you cannot represent your own hole state faithfully, and structural diff/undo across a save boundary becomes unsound. **IR (or IR + a layout/comment side-table) must be the store.**

---

## 5. The decision, stated as a table

| Target | Inscrutability | Fidelity | Interop | Verdict |
|---|---|---|---|---|
| **Raw IR** | Severe — `Apply(Apply(extend…))` | Total | Perfect (CIDs, `share`, packages) | Wrong for humans, right for the wire |
| **Surface AST** | Low | Lossy (comments, holes) | Requires a second desugaring you now own | Wrong as core; right as a *view* |
| **Editable / projection over IR** | Low, because you choose the atomicity | Total, because IR is underneath | Good — serialize to IR, render to text on demand | **Right** |

This is why `morph` is the package to read first: it already defines `Editable`, `Projection`, and `Buffer` (projection + undo/redo + optional analysis, where "new buffers and code edits clear analysis. Navigation keeps analysis") [^4]. That last line is a design decision worth copying verbatim: **navigation must not invalidate type information; only edits do.**

Note also morph's stated non-goals: "loading modules or running programs" and "binding keys to transformations" [^4]. That boundary is the IDE-shaped hole you're proposing to fill — module loading, workspace, keymaps. Which means your work is *above* morph, not a rewrite of it.

---

## 6. The fork in the road

There is one scenario where the surface language legitimately becomes the target: **if you are building a new surface language with its own independent type system** — richer patterns, type classes, whatever — then the surface AST is where your types live, and IR is a *compilation output*. The spec anticipates this: "Fancy your own type system? Write your own and keep the editor and runtimes" [^7].

In that case a structural editor over IR would *lose* your type information, because IR has no place to put it. You'd need either (a) an editor over the surface AST with IR as a backend, or (b) IR plus an analysis side-table keyed by node path.

Note what this costs: that test snapshot list shows types are currently recomputable from IR alone, per node, on demand. The moment your type system needs surface-only information, you lose that property and must persist analysis. That's a significant architectural tax — so only take this fork if the surface language genuinely earns it.

**If EYG's existing surface language is what you're editing, don't take the fork.** It has no semantics of its own [^2], so there is nothing to preserve above IR.

---

## 7. Practical consequences for your IDE

1. **Store `.eyg.json` (IR); render as sugar.** EYG already runs both extensions identically [^2], so this is a supported path, not a fork.
2. **Draw the atomicity line deliberately.** A record displayed as `{name, age}` is one editing unit; the `extend(extend(empty))` chain is four. Decide per construct, and make `Editable` the single place that decision lives [^4].
3. **Every surface construct needs a canonical inverse.** Given an `extend` chain, which record literal do you print? Given nested unary lambdas, do you re-merge to `(x, y)`? Without a deterministic answer, editing and saving flip-flop and structural diff becomes noise.
4. **Never let navigation clear analysis** [^4]. Continuous inference is your main UX advantage over a text editor.
5. **Keep the parser in the loop for interop.** `.eyg` files, `import` of `.eyg` paths [^6], and other people's editors all need it. Your editor is not the only writer.
6. **Don't rebuild highlighting.** There is already a `vscode-eyg` extension shipping the canonical TextMate grammar [^8] [^1]; reuse the grammar for any text-mode surface.

The one-line version: **IR is your storage format, `Editable` is your data model, the surface language is your rendering — and the type checker is a service you call, never a thing you replace.**

**References**

[^1]: [CrowdHailer/eyg-lang GitHub Repo](https://github.com/CrowdHailer/eyg-lang) (6%)
[^2]: [EYG news: An unreasonably practical update for EYG.](https://eyg.run/news/editions/8) (5%)
[^3]: [guides/embedding_in_gleam.md](https://github.com/CrowdHailer/eyg-lang/blob/main/guides/embedding_in_gleam.md) (16%)
[^4]: [packages/morph/README.md](https://github.com/CrowdHailer/eyg-lang/blob/main/packages/morph/README.md) (6%)
[^5]: [The evolution of a structural code editor](https://crowdhailer.me/2025-01-02/the-evolution-of-a-structural-code-editor/) (26%)
[^6]: [guides/syntax.md](https://github.com/CrowdHailer/eyg-lang/blob/main/guides/syntax.md) (39%)
[^7]: [eyg-lang/spec at main · CrowdHailer/eyg-lang · GitHub](https://github.com/CrowdHailer/eyg-lang/tree/main/spec) (4%)
[^8]: [packages/vscode-eyg/README.md](https://github.com/CrowdHailer/eyg-lang/blob/main/packages/vscode-eyg/README.md) (1%)

---

**You**

What other academic research should we consider when designing an effective structural editor? And what does it add to our considerations?

---

**Assistant**

I'll dig into the literature — there's a lot of relevant work beyond the structure-editor canon, especially in HCI evaluation and tree-document infrastructure.

## 1. The empirical HCI literature — the part usually skipped

Most structure-editor projects cite the type theory and ignore the experiments. The experiments are more useful to you right now.

**The 1988 selection-semantics study is the most directly relevant paper in the entire literature, and almost nobody cites it.** Forty students in an intro-programming course used a structure editor whose *selection semantics* for `extend` was varied across four conditions: (1) inflexible — disabled unless the selected node is a list element; (2) statement — silently replace a non-list statement with a begin-end block; (3) tree-walk — recurse up to the nearest list element; (4) combined — statement first, then tree-walk [^1]. The paper names three specific user misconceptions it was correcting:

- **statement-as-list-element** — believing any statement can be a sequence
- **adjacent-as-sibling** — believing the node after a construct is its sibling
- **ignore-optional-placeholders** — not seeing empty optional slots as targets

Nobody resolves all three: each fix "can further confuse" one of the others, and the paper concludes some situations are "ambiguous, depending on the programming goal" [^1]. **What this adds:** EYG's navigation ambiguity (structure order vs. screen order, `Apply(Select(...))` vs. `user.name`) is a 38-year-old characterized problem, and the taxonomy of misconceptions is a free test suite. Write those three misconceptions as property-test cases before designing keybindings.

**Projectional editing has been measured, twice, with the same shape of result.** A controlled experiment with 19 graduate students and industrial developers found projectional editing "efficient for basic-editing tasks," with "editing strategies and typical errors" differing from parser-based editing; complex tasks "require substantial experience and a better understanding of the abstract-syntax-tree structure," after which it is also efficient — and there is "a tradeoff between fewer typing mistakes and an increased complexity of code editing" [^2] [^3]. Voelter's earlier interview study had already found the same split: users value language composition highly (median 1 on a 1–2 scale) while finding the editing experience "unfamiliar" and problematic [^4] [^5]. **What this adds:** the crossover point is the thing to design for, and "fewer mistakes, more effort per edit" is the exchange rate you're offering. It also validates EYG's move toward grammar-cells-style tactics — Voelter's later work shows grammar cells give a "consistent and intuitive 'text editor-like' user experience" *without* sacrificing composability [^6].

**The honest efficiency numbers.** Sandblocks (CHI 2023, n=18) found participants **21% slower in JavaScript, 34% in Clojure, 95% in RegExp** than with a text editor, even after minimal training — median total task time 243s vs. 181s — yet participants rated editing as "natural" at 6/7 [^7] [^8] [^9]. Two things follow: the slowdown is *language-and-task dependent*, and **subjective naturalness does not predict objective speed**. tylr's study found the same: "a few participants completed some tasks more quickly using tylr than with text, but were in general slowed by a number of limitations" [^10].

**The adoption literature is thin and says so.** A bibliometric case study asked directly "why structure editors, despite their potential to help programmers overcome barriers, have not been accepted or commercialized," and concluded that structure editors were not widely used in education largely because *none of the reviewed papers presented empirical evidence* [^11] [^12]. An earlier survey found users rating the structure editor "slightly better" on readability and clarity while measuring almost no efficiency difference (2%), and 61% saying they'd try one — with refusals citing switching cost, not quality [^13]. Meanwhile "Structure Editors: Old Hat or Future Vision?" documents the mismatch between subjective ratings and measured performance [^14].

**What this adds:** publish your evaluation, not just your editor. The field's credibility problem is your opportunity — a single well-run within-subjects study on EYG's TUI would be a contribution.

**Cursorless is the best natural experiment in structural targeting.** Its solution to "which node do I mean" is to *decorate every token with a spoken name* and compose targets from marks, modifiers and scopes ("chuck funk blue whale") [^15] [^16]. Practitioners report command **chaining is non-negotiable** ("otherwise it would not be possible to get close to keyboard performance"), proficiency takes "around a month," and the visual decoration must be learned alongside the commands [^17]. **What this adds:** a modality-independent answer to selection — *name the node in the notation itself* — and hard data on the learning curve cost of a structural vocabulary. If EYG adopts a spoken or searchable "go to node" command, that's Cursorless's design, already validated.

---

## 2. Hybrid architectures: keep text, add structure

**Deuce (ICSE 2018) is the paper to copy for the plugin strategy you asked about last turn.** It keeps a plain text buffer and overlays *clickable widgets* for structural selection plus a contextual menu of transformations; a controlled study with 21 participants found structural selection **preferred** to text selection and "possibly faster overall once users gain experience" [^18] [^19] [^20]. It also handles the thing that will bite you in refactoring: when a transformation would capture a variable or move a definition above its dependency, it "makes secondary edits (alpha-renaming variables and moving dependencies)" rather than refusing [^18]. **What this adds:** a validated middle path — text remains the substrate, structure is an affordance layer — which is exactly what a VS Code custom editor or an Emacs minor mode can host. Frame-based editing occupies the same niche, structuring statements but leaving expressions textual [^21].

**Output-directed / prodirect manipulation (Sketch-n-Sketch).** Direct manipulation of a program's *output* corresponds to edits of the program, with "ordinary text editing remain[ing] possible at any time" so that mouse actions never disable future manipulation; the enabling machinery is domain-agnostic **provenance tracing** mapping output values back to source locations [^22] [^23] [^24]. **What this adds:** EYG's TUI already displays values — this is the research program for making those values *editable handles on the program*, and the provenance-tracing scheme is the implementation technique. It's the strongest argument for EYG's "editor = shell" bet, which I flagged last turn as a conflation risk: prodirect manipulation is what makes the conflation pay off. The current wave of work explicitly frames this as the fourth generation of "program editing beyond text" [^25].

---

## 3. The semantics of incompleteness — beyond Hazelnut

You know Hazelnut [^26] [^27]. The follow-on work is where the practical specifications live:

| Paper | What it adds for EYG |
|---|---|
| **Hazel Live** | Evaluation *proceeds around holes*, tracking the closure around each hole instance as it flows, so an incomplete program still produces meaningful results rather than aborting [^28] [^29] — directly relevant to a shell that must run while holes exist |
| **Peanut (live pattern matching with holes)** | How to make `match` work when patterns are incomplete — EYG has `match` in the surface language [^30] |
| **Polymorphism with typed holes** | Extending holes to System F-style polymorphism with mechanized metatheory; Hazel's ongoing maturity story [^31] |
| **Total type error localization and recovery with holes (POPL'24)** | Every type error gets *localized* to a marked node rather than a message about the whole program — the principled version of EYG's `?` + required-type annotation [^32] |
| **A live stepper for typed expressions with holes** | A **commutativity theorem**: edits to holes continue from the previous evaluation state instead of restarting [^33] — this is *the* theory for EYG's type-safe hot reload |
| **Hazelnut Live's core calculus + Hazel as a whole** | The reference implementation is a web-based Elm-like environment built around typed-hole-driven development [^34] [^35] |

**Incremental bidirectional typing (OOPSLA 2025, Distinguished Paper) is the one to read for performance.** Malcom propagates type information through a marked-and-annotated program via the base bidirectional system, maintains extra pointers from bound variables to their binding sites, and uses **order-maintenance data structures** to keep those pointers and prioritize update propagation — proven equivalent to naive reanalysis in Agda, and measured at **275.96× speedup** overall with "hardly any growth" as programs scale, versus linear growth for from-scratch checking [^36] [^37] [^38]. **What this adds:** "typecheck on every keystroke" is a solved engineering problem with a published algorithm and a reproducible benchmark. Combined with `morph`'s existing rule that navigation preserves analysis, this gives EYG a defensible performance architecture rather than a hope.

---

## 4. Tree infrastructure: diff, merge, collaboration, undo

You know structural diff is EYG's biggest gap. The research base is deeper than you'd expect:

- **Horwitz, Prins & Reps (1989)** established semantic diff — comparing *behavior* rather than text, on the assumption that behavioral differences "rather than differences in the text, are significant and must be preserved" [^39].
- **Verified three-way program merge (2018)** describes an **n-way AST diff algorithm** and represents program versions "as edits applied to a shared program **with holes**" [^40]. That's the same data structure EYG already has. This is the single best paper for closing your diff gap.
- **SafeMerge** shows how to *verify* semantic conflict-freedom compositionally, combining dependence analysis with relational reasoning [^41].
- **Benchmarks now exist**: refactoring- and semantics-aware AST differencing tools with an accuracy benchmark for diff tools [^42] [^43] — so you can measure your diff instead of eyeballing it.
- **treeOPT and multi-level editing** extend operational transformation recursively over tree levels, giving "the possibility of working at different granularity levels" and better semantic consistency than linear models [^44] [^45] [^46]; OT's scope now routinely covers tree-structured documents and group undo [^47]. **What this adds:** the tree-document literature solves *undo*, *awareness*, and *conflict granularity* as well as real-time collaboration — and per-node operation logs are how you get "who changed what subtree," which is what code review over a tree actually needs.

---

## 5. Evaluation instruments you can apply this week

**Cognitive Dimensions of Notations (Green & Petre) is the highest-leverage framework in this entire answer.** It is a "broad-brush evaluation technique" with a small vocabulary for the "cognitively-relevant aspects of structure," designed to show how design choices trade off against each other [^48] [^49]; it ships as **checklists** whose purpose is that "serious problems are not overlooked," paired with standard **design manoeuvres** each carrying "a likely trade-off cost on other aspects" [^50]. Crucially, no dimension is good or bad on its own — "evaluation must always take into account the activities to be supported" [^51].

Applied to EYG, the dimensions immediately produce your defect list:

| Dimension | EYG symptom |
|---|---|
| **Viscosity** (resistance to change; repetition vs. knock-on) | no multi-select or structural clipboard → every similar edit repeated |
| **Visibility** | values truncated/uniformly printed; tree structure hidden during text-order navigation |
| **Premature commitment** | having to choose a construct before knowing its contents (mitigated by holes) |
| **Hidden dependencies** | scope/binding invisible except in the action menu's variable list |
| **Role-expressiveness** | icon set for transforms is the fix; key-only was the violation |
| **Error-proneness** | low for syntax, but destructive transforms with no preview |
| **Secondary notation** | **comments, blank lines, layout have no home** — the dimension that names your `Vacant`-comment / round-trip problem |
| **Progressive evaluation** | strong: shell + type-safe reload |
| **Closeness of mapping** | strong: domain constructs are the editing units |

The framework also tells you *how* to fix things: "design manoeuvres" like abstraction-hiding, provisionality, or secondary-notation support, each with an explicit trade-off. That's a principled answer to "should I add X" instead of taste.

**Shneiderman's direct-manipulation theory supplies the cognitive mechanism.** His syntactic/semantic model of the user's task distinguishes two kinds of long-term knowledge — **syntactic** (how to express it) and **semantic** (what it means) — and predicts that reducing syntactic load shifts effort to semantic load [^52] [^53]. Direct manipulation also demands "continuous representation" with rapid, reversible, incremental actions and immediate visible feedback [^54], and is argued to make interfaces "comprehensible, predictable and controllable" [^55]. **What this adds:** the precise diagnosis of why structure editors disappoint — they delete syntax errors but *increase the semantic knowledge required at each keystroke* (you must know the type, the scope, the valid children). Every design decision that hides semantics is buying back the win. It also predicts the failure mode of icons-without-feedback: reversibility and preview are constitutive of direct manipulation, not decoration.

---

## 6. What this changes for the EYG IDE, concretely

| Decision | Research basis | Action |
|---|---|---|
| Navigation model | 1988 selection semantics [^1] | Adopt the "combined" strategy (specific → tree-walk fallback), and encode the three misconceptions as property tests |
| Keybinding discoverability | Shneiderman semantic load; Cursorless proficiency curve [^17] | Preview-before-commit for destructive transforms; a chained, searchable node reference language |
| Perf architecture | Malcom order maintenance [^36] | Binding pointers + order maintenance; benchmark against from-scratch as they did |
| Holes in more places | Peanut / polymorphism / POPL'24 [^30] [^31] [^32] | Type holes, pattern holes, and *localized* error nodes |
| Running incomplete programs | Hazel Live hole closures [^28]; stepper commutativity [^33] | Persist evaluation state across hole-filling edits |
| Structural diff | Verified n-way AST diff with holes [^40]; benchmarks [^42] | Represent versions as edits to a shared program-with-holes |
| Collaboration / undo | treeOPT, multi-level [^44] [^46] | Per-node operation log with tombstones |
| Text-mode host plugins | Deuce [^18] | Widget-on-text + transformation menu over the LSP sketch from last turn |
| Value editing | Sketch-n-Sketch provenance [^22] | Trace output values to node paths; make them draggable |
| Whole-design audit | Cognitive Dimensions [^50] [^51] | Run the checklist against every UI decision; log the trade-off each manoeuvre costs |
| Evaluation | Sandblocks [^7]; bibliometrics gap [^11] | Within-subjects study, task-time + preference, reported separately — they diverge |

## 7. Reading order

1. **Green & Petre, Cognitive Dimensions** — one evening, changes how you argue about design [^50].
2. **1988 selection semantics** — two pages of findings you can act on immediately [^1].
3. **Deuce** — the architecture for every host-editor plugin path [^18].
4. **Verified three-way program merge** — the highest-value missing feature, already solved [^40].
5. **Malcom** — the performance paper, with a benchmark protocol you can copy [^36].
6. **Hazel Live + Peanut + total error localization** — the semantics of `?` at full generality [^28] [^30] [^32].
7. **Voelter's mbeddr lessons** — the institutional version of everything above: what a decade of shipping a projectional editor actually cost [^56].

The through-line: **the type theory tells you what states are legal; the HCI tells you which legal states humans can actually reach.** EYG is unusually strong on the first and, like almost everyone in this space, has published nothing on the second.

**References**

[^1]: [Fine tuning selection semantics in a structure editor based ...](https://dl.acm.org/doi/pdf/10.1145/54386.54400) (0%)
[^2]: [Efficiency of projectional editing: a controlled experiment](https://doi.org/10.1145/2950290.2950315) (1%)
[^3]: [Efficiency of projectional editing: a controlled experiment](https://dl.acm.org/doi/10.1145/2950290.2950315) (1%)
[^4]: [Towards User-Friendly Projectional Editors Markus Voelter1, Janet Siegmund2,](https://mbeddr.com/files/projectionalEditing-sle2014.pdf) (0%)
[^5]: [Towards User-Friendly Projectional Editors](https://voelter.de/data/pub/projectionalEditing-sle2014.pdf) (1%)
[^6]: [Efficient Development of Consistent Projectional Editors using Grammar ...](https://dl.acm.org/doi/epdf/10.1145/2997364.2997365) (1%)
[^7]: [Structured Editing for All: Deriving Usable Structured Editors from Grammars | Proceedings of the 2023 CHI Conference on Human Factors in Computing Systems](https://dl.acm.org/doi/abs/10.1145/3544548.3580785) (1%)
[^8]: [Structured Editing for All: Deriving Usable Structured Editors From Grammars - CHI '23](https://programs.sigchi.org/chi/2023/program/content/96415) (1%)
[^9]: [Structured Editing for All: Deriving Usable Structured Editors from Grammars | Proceedings of the 2023 CHI Conference on Human Factors in Computing Systems](https://dl.acm.org/doi/10.1145/3544548.3580785) (0%)
[^10]: [tylr: a tiny tile-based structure editor | Proceedings of the 7th ACM SIGPLAN International Workshop on Type-Driven Development](https://dl.acm.org/doi/10.1145/3546196.3550164) (1%)
[^11]: [[2107.09038] Code and Structure Editing for Teaching: A Case Study in using Bibliometrics to Guide Computer Science Research](https://ar5iv.labs.arxiv.org/html/2107.09038) (1%)
[^12]: [Code and Structure Editing for Teaching: A Case Study in using ...](https://arxiv.org/pdf/2107.09038) (0%)
[^13]: [ADVANCES IN STRUCTURE EDITORS](https://www.scitepress.org/PublishedPapers/2011/34286/34286.pdf) (8%)
[^14]: [(PDF) Structure Editors: Old Hat or Future Vision?](https://www.researchgate.net/publication/287314699_Structure_Editors_Old_Hat_or_Future_Vision) (0%)
[^15]: [cursorless-dev/cursorless: Don't let the cursor slow you down](https://github.com/cursorless-dev/cursorless) (2%)
[^16]: [Targets | Cursorless](https://www.cursorless.org/docs/user/targets/) (1%)
[^17]: [Voice coding experiences for developers with physical impairments](https://doi.org/10.1108/jet-02-2024-0021) (3%)
[^18]: [Deuce: A Lightweight User Interface for Structured Editing](https://arxiv.org/html/1707.00015v2) (10%)
[^19]: [Deuce: A Lightweight User Interface for Structured Editing](https://dl.acm.org/doi/10.1145/3180155.3180165) (1%)
[^20]: [Deuce: A Lightweight User Interface for Structured Editing (* ICSE 2018](https://conf.researchr.org/details/icse-2018/icse-2018-Technical-Papers/7/Deuce-A-Lightweight-User-Interface-for-Structured-Editing) (1%)
[^21]: [Structured Editing for All: Deriving Usable Structured Editors from ...](https://dl.acm.org/doi/fullHtml/10.1145/3544548.3580785) (0%)
[^22]: [Sketch-n-Sketch: Output-Directed Programming for SVG](https://arxiv.org/abs/1907.10699) (10%)
[^23]: [Programmatic and Direct Manipulation, Together at Last Ravi Chugh | Brian](https://arxiv.org/pdf/1507.02988) (1%)
[^24]: [Prodirect Manipulation: Bidirectional Programming for the Masses Ravi Chugh](https://arxiv.org/pdf/1510.06788) (0%)
[^25]: [Direct Manipulation and Natural Language Programming, Together at Last?](https://arxiv.org/html/2608.26359v1) (1%)
[^26]: [Hazelnut: A Bidirectionally Typed Structure Editor Calculus](https://arxiv.org/abs/1607.04180) (8%)
[^27]: [Hazelnut: a bidirectionally typed structure editor calculus](https://dl.acm.org/doi/10.1145/3093333.3009900) (4%)
[^28]: [Live Functional Programming with Typed Holes](https://arxiv.org/pdf/1805.00155) (1%)
[^29]: [Live Functional Programming with Typed Holes - arXiv.org](https://arxiv.org/html/1805.00155v1) (1%)
[^30]: [Live Pattern Matching with Typed Holes](https://hazel.org/papers/peanut-oopsla2023.pdf) (0%)
[^31]: [Polymorphism with Typed Holes](https://hazel.org/papers/polymorphism-tfp24.pdf) (0%)
[^32]: [Total Type Error Localization and Recovery with Holes](https://hazel.org/papers/marking-popl24.pdf) (0%)
[^33]: [Toward a Live Stepper for Typed Expressions with Holes](https://hazel.org/live-2017.pdf) (1%)
[^34]: [Hazel, a live functional programming environment featuring typed holes.](https://hazel.org/) (0%)
[^35]: [Hazel: Live Functional Programming with Typed Holes](https://web.eecs.umich.edu/~comar/projects/hazel/) (1%)
[^36]: [Incremental Bidirectional Typing via Order Maintenance | Proceedings of the ACM on Programming Languages](https://dl.acm.org/doi/10.1145/3763117) (8%)
[^37]: [Incremental Bidirectional Typing via Order Maintenance](https://web.eecs.umich.edu/~comar/papers/2025-incremental-typing-oopsla.pdf) (2%)
[^38]: [Incremental Bidirectional Typing via Order Maintenance](https://arxiv.org/pdf/2504.08946) (2%)
[^39]: [Integrating noninterfering versions of programs | ACM Transactions on Programming Languages and Systems](https://dl.acm.org/doi/10.1145/65979.65980) (1%)
[^40]: [Verified Three-Way Program Merge](https://www.cs.utexas.edu/~isil/verified-merge.pdf) (0%)
[^41]: [Verifying Semantic Conflict-Freedom in Three-Way Program Merges](https://arxiv.org/abs/1802.06551) (1%)
[^42]: [A Novel Refactoring and Semantic Aware Abstract Syntax Tree Differencing Tool and a Benchmark for Evaluating the Accuracy of Diff Tools | ACM Transactions on Software Engineering and Methodology](https://dl.acm.org/doi/10.1145/3696002) (1%)
[^43]: [A Novel Refactoring and Semantic Aware Abstract Syntax Tree Differencing Tool and a Benchmark for Evaluating the Accuracy of Diff Tools](https://arxiv.org/html/2403.05939) (0%)
[^44]: [Customizable Collaborative Editor Relying on treeOPT Algorithm](https://members.loria.fr/CIgnat/files/pdf/IgnatECSCW03.pdf) (1%)
[^45]: [Tree-based model algorithm for maintaining consistency in real-time collaborative editing systems](https://members.loria.fr/CIgnat/files/pdf/IgnatCEW02.pdf) (3%)
[^46]: [Multi-level Editing of Hierarchical Documents](https://link.springer.com/article/10.1007/s10606-007-9071-2?code=67254ec1-4933-47ef-bcf7-137f1f68ceac&error=cookies_not_supported) (3%)
[^47]: [Operational transformation - Wikipedia](https://en.wikipedia.org/wiki/Operational_transformation) (1%)
[^48]: [Usability Analysis of Visual Programming Environments: a ‘cognitive dimensions’](https://web.engr.oregonstate.edu/~burnett/CS589and584/CS589-papers/CogDimsPaper.pdf) (1%)
[^49]: [Cognitive Dimensions of Notations](https://www.cl.cam.ac.uk/~afb21/CognitiveDimensions/papers/Green1989.pdf) (1%)
[^50]: [None](https://www.cl.cam.ac.uk/~afb21/CognitiveDimensions/CDtutorial.pdf) (1%)
[^51]: [Notational Systems – the Cognitive Dimensions of Notations framework](https://www.cl.cam.ac.uk/~afb21/publications/BlackwellGreen-CDsChapter.pdf) (9%)
[^52]: [Direct Manipulation: - UMD Computer Science](https://www.cs.umd.edu/users/ben/papers/Shneiderman1983Direct.pdf) (0%)
[^53]: [Step Beyond Programming](http://www.cs.umd.edu/hcil/trs/83-01/83-01-published.pdf) (1%)
[^54]: [Direct manipulation interface - Wikipedia](https://en.wikipedia.org/wiki/Direct_manipulation_interface) (1%)
[^55]: [Direct | Manipulation for Comprehensible, | Predictable and Controllable | User](https://www.cs.umd.edu/~ben/papers/Shneiderman1997Direct.pdf) (0%)
[^56]: [Lessons Learned from Developing mbeddr](https://voelter.de/data/pub/voelterEtAl2017-buildingMbeddr.pdf) (1%)

---

**You**

I want to build 3 new "structured editors" for EYG as experiments in better implementations of code/program editing. How would I define them to ensure I get a good taste of the variety of experiences I can provide developers? I want project shortnames/titles, project briefs, reason why it is uniquely interesting to a developer, a design/architecture overview, pitfalls/avoidances, brief set of principles/best practices, and links to further resources, at least, but I want you to add any other information I'd need to know when starting deep planning for each project.

---

**Assistant**

I'll verify the resource links, then design the three projects for maximum span.

## 0. The design axis that makes three projects worth building

If all three projects are "structural editor, different keys," you learn one thing three times. Pick three that sit at **different points on the same axis** so results are comparable *and* divergent:

> **Where does the edit happen?** On the program's **behavior** (`lever`) → on the **notation** (`weave`) → on the **tree** (`lattice`).

| | `lever` | `weave` | `lattice` |
|---|---|---|---|
| **Edit happens on** | the output / values | the text | the tree |
| **Truth of the document** | IR + evaluation trace | text (IR derived) | IR |
| **Targeting model** | click a rendered value (provenance) | hover a text region (polygon/CST node) | move a cursor between nodes (zipper path) |
| **Input modality** | mouse/touch-first, keys as fallback | text-first, structure on demand | keyboard-first, icons for discovery |
| **Host** | web shell (Lustre) | LSP + VS Code/Emacs/Neovim plugins | web workbench + TUI parity |
| **The bet** | programmers think in examples | programmers won't leave their editor | programmers accept the tree if it looks right |
| **Failure mode it probes** | can't express the edit you want | structure feels bolted-on | structure feels alien |
| **Falsifiable claim** | Pointer edits on values beat typing for ≥40% of small-program tasks | Structural selection + transformation menu beats plain text after ~2h exposure | A cell-based multi-notation tree editor scales to 5k-node programs at <50ms typecheck |

Each is a *different answer to the same question*, so three results are worth more than three variants of one.

---

# 1. `lever` — the output-directed editor

**One-liner.** EYG's shell shows you values; `lever` makes those values into handles you can drag, and synthesizes the program edit that makes the drag true.

### Brief

You run an EYG program. Its result renders in a canvas — a record becomes a form, a list becomes a stack of rows, a number becomes a slider, a `match` on a tag becomes a tabbed switcher. You drag a value or edit a field; `lever` computes *which node in the IR* produced that value, proposes a minimal edit, and applies it. The code pane updates and re-evaluates. You can drop back to structural or text editing at any time without losing the ability to keep dragging.

This is **output-directed programming** [^1]: direct manipulation of the program's output corresponds to writing code, and "edits not possible with the mouse can still be enacted through ordinary text edits" — with the program remaining the primary representation so that text edits "do not disable future direct manipulation actions." The enabling machinery is a **domain-agnostic provenance tracing scheme** mapping output values back to source locations [^1], plus EYG's existing shell and managed effects.

### Why a developer finds this uniquely interesting

Because refactoring-by-example is the one thing text editors cannot do and structure editors have never tried. "Make every card in this list 4px wider" is expressed by dragging *one* card and having `lever` infer the constant, or the arithmetic relationship, or the new parameter — you edit the **generative relationship**, not 30 instances. And you get it without a schema: the value *is* the interface.

### Architecture

| Layer | Design |
|---|---|
| **Document** | `.eyg.json` IR (canonical). No CST needed — this is `lever`'s great advantage over `weave` |
| **Evaluation** | `gleam_ir` interpreter in-browser, or a remote runtime over a typed protocol. Must expose a **value→node-path** side table on every evaluation |
| **Provenance** | Parse-tree-guided: every value constructor carries the lens path that produced it (field index, cons position, match branch, function application). This is the core research component |
| **Lenses** | Bidirectional: `get : IR → Value`, `put : Value × Value → Edit option`. Start with constants, record fields, list elements, arithmetic operands |
| **Edit synthesis** | Edit = `Replace(path, node) | Abstract(path, new let/lambda) | Parameterize(path, occurrence-set)`. Rank candidates; show top 3 with previews |
| **Ambiguity UI** | When N programs yield the same output, a chooser (Sketch-n-Sketch presents transformations in a floating menu) |
| **Effects** | Re-running effectful code on every drag is impossible. Freshness gate: pure subexpression → live; effectful → explicit "re-run" with a stable snapshot |
| **Undo** | Per-gesture transactions; a drag is one undo unit, not 200 |

### The three hard problems

1. **Ambiguity.** Many IR edits produce identical output. Without a chooser you get silently wrong refactors.
2. **Non-invertibility.** Some value changes are unreachable by any small edit (e.g. deleting a branch that produced a value). Must degrade to "show me the code that made this" rather than guess.
3. **Latency.** Dragging requires <16 ms feedback, which means either incremental evaluation or a client-side cached value graph with deferred re-eval.

### Pitfalls to avoid

- **Do not make the canvas the only surface.** Without a visible code pane, users can't learn what their drags mean — and they can't escape when the edit is inexpressible [^1].
- **Do not trace provenance through an optimizing interpreter.** Optimizations destroy the correspondence you depend on. Trace first, optimize later, or keep a shadow trace mode.
- **Don't re-run effects on drag.** Snapshot and gate.
- **Don't over-generalize lenses.** Start with 4 node kinds. A general bidirectional-lens library is a separate 6-month project.
- **Don't let the inferred edit be invisible.** Always show the diff of the code change before/after; a silent refactor is a trust bug.
- **Don't target EYG's full effect system in v1.** Pick pure expressions plus one effectful demo.

### Principles

1. Every visual affordance must be *reverse-mappable* to a node path, or it doesn't ship.
2. Preview before apply; apply must be one undo.
3. The canvas is a *view of the program*, never a parallel model.
4. Synthetic edits are refactorings: they must respect scope, capture, and types (alpha-rename if a drag would capture a variable).
5. When inference fails, say exactly why, in terms of the code.
6. Text and pointer edits must compose in both directions, indefinitely.

### Milestones

| | Goal | Learn-or-kill signal |
|---|---|---|
| **M0** (1 wk) | Render EYG values as widgets from an IR; no editing | Can every `gleam_ir` value be rendered generically? |
| **M1** (2 wk) | Constants: drag a number, patch the literal | Is provenance tracing through `apply`/`let` tractable? |
| **M2** (2 wk) | Record field + list element lenses | How often is the naive edit ambiguous? Log a rate |
| **M3** (3 wk) | Parameterization: "apply this to all occurrences" | Does the chooser UI resolve ambiguity in <3 s? |
| **M4** (2 wk) | Effects gating + study | — |

### Evaluation

Within-subjects, n≈12–16, 8 EYG tasks (3 pure-value edits, 3 relationship-generalizations, 2 control tasks only expressible in code). Metrics: task time, **error rate**, edit-undo rate, and preference — reported *separately*, since subjective naturalness does not predict speed.

### Resources

- [Sketch-n-Sketch: Output-Directed Programming for SVG](https://arxiv.org/abs/1907.10699) — the paradigm and the provenance scheme [^1]
- [Sketch-n-Sketch project site](https://ravichugh.github.io/sketch-n-sketch/) and [repo](https://github.com/ravichugh/sketch-n-sketch) — includes a *structured editing with holes* prototype worth reading alongside EYG
- [Programmatic and Direct Manipulation, Together at Last](https://arxiv.org/html/1507.02988v3) — the earlier, simpler formulation
- [Hazel](https://hazel.org/) — for running incomplete programs around holes [^2]
- [awesome-structure-editors](https://github.com/yairchu/awesome-structure-editors) — for prior output-directed projects [^3]

---

# 2. `weave` — the structural editor that lives inside text editors

**One-liner.** One core, three thin host adapters: structural selection and transformations as an affordance layer over `.eyg` text, delivered by LSP.

### Brief

`.eyg` files stay text. In VS Code (or Codium), Emacs, and Neovim you get: structural selection (select the whole `match` arm, the enclosing `let`, the argument list), a contextual transformation menu, hole navigation, inline expected types, and a structural clipboard — all driven by one LSP server so behaviour is identical in all three hosts. Nothing about the file changes format; git, review and `grep` keep working.

The design target is **Deuce**: "clickable widgets atop the source code that allow the user to structurally select the unstructured text for subexpressions" plus "a lightweight, interactive menu of potential transformations based on the current selections," with a study of 21 participants finding structural selection preferred over text selection and "possibly faster overall once users gain experience" [^4]. Also note Deuce's modality discipline: widgets appear only while Shift is held, Escape returns to plain text mode, and otherwise "the editor is a standard, monospace code editor with familiar, unrestricted access" [^4].

### Why a developer finds this uniquely interesting

Because it is the only one of the three they can adopt *today, in their own workflow, on their own repo.* No new editor, no new file format, no loss of git history. And the moment structure is available, the transformations that are tedious in text — wrap in lambda, extract to `let`, case-split a `match`, add the missing branch — become one gesture. This is also the project that directly answers the community's own advice: "*structural editing needs to operate 'in the background' the way treesitter does… let people mangle the text*" [^5].

### Architecture

| Layer | Design |
|---|---|
| **Document** | `.eyg` text. IR derived on each parse. **A lossless CST is mandatory** — EYG's parser currently drops comments, so this is the project's central prerequisite |
| **Core** | Rust or Gleam library: `parse(text) → CST`, `cst → IR`, `ir → cst` (surgical, preserving trivia), selection algebra, transformation set, undo at the document level |
| **Server** | LSP: `textDocument/publishDiagnostics`, `semanticTokens`, `inlayHint`, plus custom `eyg/selectParent`, `eyg/selectChild`, `eyg/expandSelection`, `eyg/transforms(selection)`, `eyg/applyTransform`, `eyg/moveHole{Next,Prev}`, `eyg/structuralCopy/Cut/Paste` |
| **Adapters** | VS Code extension (webview-free: use decorations + `InlayHint` + code actions) • Emacs minor mode (overlays, `cursor-sensor-functions`, transient menu) • Neovim Lua (extmarks, `vim.ui.select`, `nvim_buf_set_extmark` for highlights) |
| **Text↔IR sync** | Single writer discipline: the server owns transformations, returns `TextEdit`s, never edits the buffer behind the host's back |

### The three hard problems

1. **Lossless syntax.** Comments are dropped by the current parser; block/`let` layout and blank lines have no CST home. Until `.eyg` round-trips losslessly, transformations silently reformat code — the fastest way to lose users.
2. **Neovim's ceiling.** Neovim can decorate and annotate, but cannot construct or mutate a syntax tree — structural editing there must always be *text edits computed elsewhere*. That's acceptable for `weave` (it's the point) but caps the design.
3. **Transformation soundness.** A wrap that captures a variable, or moves a definition above its use, must make *secondary* edits rather than refuse — Deuce alpha-renames and relocates dependencies. Building that dependency analysis is most of the work.

### Pitfalls to avoid

- **Don't write three editors.** If any behaviour is implemented twice, it's a bug generator. The LSP is the product; adapters are ~400 lines each.
- **Don't require structural mode.** Deuce's shift-to-reveal is the correct default: text is always the fallback.
- **Don't publish to one marketplace only.** VS Code/Codium needs **Open VSX** *and* the Microsoft marketplace; Emacs needs MELPA; Neovim needs a Lua-first install path.
- **Don't invent a second grammar.** `gleam_parser` is the parser; extend it, don't fork it.
- **Don't leak host-specific keybindings into the core.** Send semantic commands; let each host bind them.
- **Don't skip the "target positions" idea.** Polygons for whitespace between items are what make insertion possible via mouse [^4].

### Principles

1. Text is the document; structure is a lens.
2. Every structural command is available as a text edit and is undoable in one step.
3. Diagnostics and types are always-on, never modal.
4. Identical semantics across hosts; identical *idioms* per host (transient menus in Emacs, `vim.ui` in Neovim).
5. Never reformat code a user didn't touch.
6. Structural operations compose with native editing: copy text, paste structurally, and vice versa.

### Milestones

| | Goal | Learn-or-kill signal |
|---|---|---|
| **M0** (2 wk) | Lossless CST for `.eyg` + round-trip property tests on a 100-file corpus | Does 100% round-trip hold? If not, stop — everything depends on it |
| **M1** (2 wk) | LSP with diagnostics + inlay hints, VS Code adapter | Is IR↔CST mapping fast enough for per-keystroke? |
| **M2** (2 wk) | Structural selection (expand/shrink) in all three hosts | Does expand-shrink satisfy "up then down = identity" as a property test? |
| **M3** (3 wk) | Six transformations + secondary-edit dependency analysis | What fraction of transformations need alpha-rename? |
| **M4** (2 wk) | Neovim + Emacs parity, study | — |

### Evaluation

Compare: plain text vs. `weave` in the *user's own editor*, 10 tasks (4 selections, 4 transformations, 2 controls). Measure time-to-selection, transformation correctness, and whether users return to text mode (a proxy for trust). Deuce's precedent gives you a comparison baseline, not a result to assume.

### Resources

- [Deuce: A Lightweight User Interface for Structured Editing](https://arxiv.org/abs/1707.00015) — the design and the study [^4]; [PDF](https://jlubin.net/assets/icse18.pdf)
- [Deuce slides](https://ravichugh.github.io/sketch-n-sketch/static/documents/deuce-icse2018-slides.pdf) — the `EditorState`/`Result` model is directly reusable
- [tree-edit](https://github.com/ethan-leba/tree-edit), [symex](https://github.com/drym-org/symex.el) — Emacs structural-over-text precedent
- [Cursorless](https://www.cursorless.org/) — for chained, name-based targeting as a keyboard alternative to expand/shrink
- [EYG syntax guide](https://github.com/CrowdHailer/eyg-lang/blob/main/guides/syntax.md) — the surface language you must round-trip [^6]
- [EYG embedding guide](https://github.com/CrowdHailer/eyg-lang/blob/main/guides/embedding_in_gleam.md) — the `tree` module for decoding IR JSON [^7]

---

# 3. `lattice` — the projectional workbench with per-node notation

**One-liner.** The tree as the only truth, with the notation for each node a *choice*, not a fixed rendering — and structural versioning built in from day one.

### Brief

`lattice` is a keyboard-first, cell-based projectional editor in the MPS tradition: each IR node type has an *editor* composed of cells (constant / property / child), and cells double as both view and controller. Its two departures from EYG's current TUI:

1. **Notation plurality.** Any node can be projected in one of several registered notations — source-like sugar, a table (records, lists), a small diagram (case trees), a graph (pipelines). Notation is a persisted per-node property with a deterministic default, so a program can be mostly text-like with a schematic region.
2. **Structural versioning as a first-class citizen.** Versions are represented as edits applied to a shared program *with holes* — the same data structure EYG already has — which is how you get sound three-way merge and reviewable diffs over trees.

The research basis for (2) is the **verified three-way program merge** work, whose n-way AST diff and hole-based version representation is the best available blueprint for closing EYG's missing-diff gap; and for (1) the grammar-cells result, where derived editors give a "consistent and intuitive 'text editor-like' user experience" without losing composability.

### Why a developer finds this uniquely interesting

Because it is the only one that answers "what is this program *shaped* like?" A `match` on six tags is a table in `lattice`. A record is a row. A pipeline is a chain. You can *see* the structure you're editing rather than inferring it from indentation, and every view is guaranteed consistent with every other because they are all projections of one tree. Then: because the document is a tree with a version history, code review becomes "review this subtree change," not "review this hunk of characters."

### Architecture

| Layer | Design |
|---|---|
| **Document** | `.eyg.json` IR + a `.eyg.layout.json` sidecar (notations, comments, collapse state, blank-line hints). Sidecar is disposable but versioned |
| **Model** | `morph`'s `Editable` (editing-granularity units) + `Projection` (zipper over `Editable`) + `Buffer` (projection + undo + analysis, where edits clear analysis and navigation preserves it). **Note: `morph` is currently unpublished** [^8] — vendor it |
| **Cells** | `Cell = Constant text | Property lens | Collection(child editor list) | Child(editor)`. Editor per `Editable` variant; a grammar-cell layer derives the boring ones |
| **Notation registry** | `Notation = { id, appliesTo: Editable variant, cellTree, defaultFor }`. Layout persistence by node path |
| **Cursor** | Zipper path + a within-cell position; screen-order navigation over the *projection*, never the IR |
| **Analysis** | `gleam_analysis` on the IR; incremental per Malcom (binding pointers + order-maintenance), with the invariant that navigation never invalidates |
| **Versioning** | Commit = operation log over paths. Diff = tree alignment; merge = three-way over the shared-with-holes representation |
| **Hosts** | Web (Gleam/Lustre) primary; TUI second consumer of the same pure `update` — this is the point of keeping the core pure |

### The three hard problems

1. **Notation determinism.** If two people (or two runs) render the same IR differently, diff and merge become noise. Every notation choice must be persisted or deterministically derived, and you need a canonical-inverse rule: given an `extend` chain, *which* record literal do you print?
2. **Cell combinatorics.** N node types × M notations × K contexts explodes. Grammar cells and a small notation alphabet (≤5) contain it.
3. **Workspace scale.** Module graph, imports, cross-module navigation, and per-file collapse state. EYG's own editor is "very effective at moving through one package/module"; the large-program editor is still in progress — that's the gap `lattice` is aimed at, and it's the most expensive thing on this list.

### Pitfalls to avoid

- **Don't rebuild MPS.** EYG's IR has three child-bearing nodes (`lambda`, `apply`, `let`) plus sugar variants — that's maybe 15 editors, not 300. Scope ruthlessly.
- **Don't make notation change implicit.** A notation flip that isn't undoable and visible is a state bug.
- **Don't conflate workspace resolution with editing.** Two subsystems, two APIs.
- **Don't invent a private diff format.** Align with the published AST-diff benchmark suites so your diff can be measured, not admired.
- **Don't let the sidecar become load-bearing.** If the layout file is required to open a program, you've made a second syntax.
- **Don't ship keyboard-only.** EYG's own history is the lesson: discoverability required adding icons and menus alongside keys [^9].

### Principles

1. One tree, many projections, zero exceptions.
2. Notation is data, not code paths.
3. Screen order is the navigation truth; tree order is the semantics.
4. Navigation preserves analysis; only edits invalidate it.
5. Every version is expressible as a set of edits over a shared-with-holes base.
6. No action is mouse-only or key-only; both paths go through one `update`.

### Milestones

| | Goal | Learn-or-kill signal |
|---|---|---|
| **M0** (2 wk) | Cell framework + editors for the 3 core IR nodes, IR-only storage | Is a cell tree expressible without per-node imperative code? |
| **M1** (3 wk) | `Editable` sugar editors + zipper navigation with property tests | Do all navigation invariants hold (up/down inverse, no dead ends)? |
| **M2** (3 wk) | Notation registry + 3 notations (text, table, diagram) + layout sidecar | Does a notation switch preserve selection and undo correctly? |
| **M3** (3 wk) | Structural diff of two buffers, side-by-side | Diff clarity on 20 real EYG program pairs |
| **M4** (3 wk) | Three-way merge + TUI parity | Merge conflict rate vs. text git |

### Evaluation

Scale test first (does it survive a 5k-node program at <50 ms typecheck, 16 ms render?), then a review task: given a 30-node change, which of {unified text diff, structural diff} do reviewers comprehend faster and with fewer missed semantic changes? This is the experiment EYG most needs and nobody has run on EYG programs.

### Resources

- [JetBrains MPS](https://www.jetbrains.com/mps/) — cell-based projectional editing, the reference architecture
- [mbeddr / Voelter's projectional-editing lessons](https://voelter.de/) — a decade of shipping it, including what broke
- [Incremental Bidirectional Typing via Order Maintenance](https://arxiv.org/abs/2504.08946) (OOPSLA 2025, Distinguished Paper) — 275.96× speedup over from-scratch, with "hardly any growth" as programs scale [^10]
- Verified three-way program merge (n-way AST diff, versions as edits over a program-with-holes) — search "verified three-way program merge" plus "AST diff benchmark" for the accuracy suites
- [EYG spec: no syntax, IR as stable interface](https://github.com/CrowdHailer/eyg-lang/tree/main/spec) [^11] and [README](https://github.com/CrowdHailer/eyg-lang) [^12]
- [The evolution of a structural code editor](https://crowdhailer.me/2025-01-02/the-evolution-of-a-structural-code-editor/) — the three-generation history you're trying not to repeat [^9]

---

# 4. The shared trunk (build this once, before any of the three)

Roughly 2 weeks, and all three projects need it. Skipping it is how you end up with three incompatible experiments and no comparable results.

| Component | Why shared |
|---|---|
| **Navigation spec + property tests** | Every EYG rewrite traced to an unspecified cursor model. Write down: left/right/up/down semantics, what "the next sibling" means when screen order ≠ tree order, and the invariants (`up then down = identity`, no dead ends, no unreachable nodes). Test them in `lever`, `weave`, and `lattice` |
| **Benchmark corpus** | 20–30 EYG programs: small (10 nodes), medium (200), large (2–5k), plus 3 "realistic app" programs. All three projects measure against it |
| **Task suite** | 10 fixed tasks (see §6) so the three studies compose into one result |
| **`morph` vendored + extended** | `Editable`, `Projection`, `Buffer` are the right abstractions; extend, don't fork |
| **Keymap/command layer** | One command vocabulary (`selectParent`, `wrap`, `split`, `abstract`, `gotoHole`) that `weave` exposes as LSP commands, `lattice` exposes as keybindings, and `lever` invokes from pointer gestures |
| **Perf harness** | Measure keystroke→render and edit→typecheck, on the corpus, in CI, from M0 |
| **Evaluation protocol doc** | Tasks, metrics, consent, and the rule that preference and performance are reported separately |

---

# 5. Pitfalls common to all three

1. **Building the IDE instead of the experiment.** None of these should include a debugger, a package manager UI, or workspace resolution beyond what the experiment needs.
2. **Unspecified navigation.** Write the spec first; property-test it. This is the single most repeated failure in this field.
3. **No text escape hatch.** Every project needs a way out to text, or users strand themselves and stop.
4. **Measuring preference alone.** Sandblocks found users *slower* by 21–95% while rating the experience natural — treat liking and speed as independent variables.
5. **No diff from day one.** If you can't answer "what changed," the tool isn't reviewable and won't be used on real work.
6. **Scope creep into the surface language.** The surface language has no semantics of its own; it is a rendering. Don't add semantics there.
7. **Skipping the write-up.** Each experiment must produce a one-page finding: what we built, what we measured, what we'd do differently. Otherwise three experiments yield zero knowledge.

---

# 6. Sequencing, and how to timebox

You cannot build all three well at once. Suggested order and cost:

| Order | Project | Time to credible prototype | Time to publishable result | Why this position |
|---|---|---|---|---|
| 1 | **trunk** | 2 wk | — | Prerequisite |
| 2 | `weave` | 9 wk | +3 wk | Cheapest, highest adoption value, and its LSP + CST work is reused by the other two |
| 3 | `lever` | 9 wk | +3 wk | Highest differentiation; reuses IR + evaluator, needs no CST |
| 4 | `lattice` | 14 wk | +4 wk | Most expensive; its diff/merge machinery is itself a contribution and should ship as a standalone library usable by `weave` |

Before committing to any of them, run a **one-week spike** per project that answers its M0 question. A week of crate/package archaeology (e.g. discovering `morph` isn't published [^8], or that `.eyg` doesn't round-trip) will save you a quarter.

### The ten-task benchmark (use identically in all three)

| # | Task | What it probes |
|---|---|---|
| 1–2 | Rename a `let`-bound value across a file | Scope awareness |
| 3–4 | Add a `match` arm and give it a body containing a hole | Hole navigation + type feedback |
| 5 | Extract a subexpression into a new `let` | Structure creation |
| 6 | Wrap an expression in a lambda and apply it | Capture avoidance |
| 7 | Change an immutable record field's value | Value editing (favours `lever`) |
| 8 | Generalize one instance to all instances | Example-based abstraction (favours `lever`) |
| 9 | Reorder two independent definitions | Dependency awareness |
| 10 | Review a 20-node change | Diff comprehension (favours `lattice`) |

Tasks 1–9 are timed; task 10 scores missed semantic changes.

---

# 7. Things you still need to decide before deep planning

- **License compatibility.** Check EYG's license before vendoring or porting anything (MPS is not open in the same way; Deuce/tylr code licenses vary). Copying GPL-derived code into a permissive project is a one-way door.
- **Ambient analysis.** Decide early whether `.eyg` files get kept in a workspace index (needed for `weave`'s cross-file refactors) or analysed per file.
- **Who writes the surface parser's lossless CST.** It's the gating dependency for `weave` and the source of layout for `lattice`.
- **The notation-inverse rule.** Before any UI: given a desugared IR, what is the canonical sugar? Write it as a table in the spec repo.
- **Accessibility and modality target.** `lever` is pointer-first, `lattice` keyboard-first — decide whether each must be operable by voice/screen reader, because that changes the targeting model (Cursorless-style naming is the answer if yes).
- **Distribution and CI.** Open VSX + MS marketplace + MELPA + Lua plugin manager; property tests and the perf harness in CI from M0.
- **What "done" means for each.** A demo video is not done. Done = a written finding with numbers against the benchmark.

The unifying discipline: **one thesis per project, one falsifiable claim, one shared benchmark.** Three experiments that share a corpus and a task suite give you a real contribution — a comparative account of where structure belongs in an editor — rather than three toys.

**References**

[^1]: [Sketch-n-Sketch: Output-Directed Programming for SVG](https://arxiv.org/abs/1907.10699) (22%)
[^2]: [Hazel, a live functional programming environment featuring typed holes.](https://hazel.org/) (1%)
[^3]: [GitHub - yairchu/awesome-structure-editors: A list of projectional and structural editors · GitHub](https://github.com/yairchu/awesome-structure-editors) (1%)
[^4]: [Deuce: A Lightweight User Interface for Structured Editing](https://arxiv.org/html/1707.00015v2) (26%)
[^5]: [launching eyg.run a functional language and structural editor](https://lobste.rs/s/0ehpvv/launching_eyg_run_functional_language) (1%)
[^6]: [eyg-lang/guides/syntax.md at main · CrowdHailer/eyg-lang · GitHub](https://github.com/CrowdHailer/eyg-lang/blob/main/guides/syntax.md) (1%)
[^7]: [guides/embedding_in_gleam.md](https://github.com/CrowdHailer/eyg-lang/blob/main/guides/embedding_in_gleam.md) (4%)
[^8]: [eyg-lang/README.md at main · CrowdHailer/eyg-lang · GitHub](https://github.com/CrowdHailer/eyg-lang/blob/main/README.md) (1%)
[^9]: [The evolution of a structural code editor](https://crowdhailer.me/2025-01-02/the-evolution-of-a-structural-code-editor/) (13%)
[^10]: [Incremental Bidirectional Typing via Order Maintenance | Proceedings of the ACM on Programming Languages](https://dl.acm.org/doi/full/10.1145/3763117) (20%)
[^11]: [eyg-lang/spec at main · CrowdHailer/eyg-lang · GitHub](https://github.com/CrowdHailer/eyg-lang/tree/main/spec) (7%)
[^12]: [CrowdHailer/eyg-lang](https://github.com/crowdHailer/eyg-lang) (3%)

---

