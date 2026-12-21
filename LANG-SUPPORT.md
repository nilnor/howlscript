# Language support

Where Howlscript is supported outside this repo: syntax highlighting libraries,
editors and code hosts, and what each one needs.

**Status:** _Done_ (works and published), _Built_ (works, not yet published),
_Planned_, _Blocked_ (waiting on something outside our control), _Not started_.

## The grammars

| Grammar | Where | Status |
|---|---|---|
| TextMate | `site/grammars/howl.tmLanguage.json`, following `src/howlscript/lexer.lua` | Done. Used by the site and the VS Code extension, whose test runs it over the specs and the docs' examples |
| tree-sitter | Planned: `grammar.js` and the scanner here, the generated parser in a separate `tree-sitter-howlscript` repo | Planned, last on the roadmap |

## Highlighting libraries

| Library | Used by | Format | Status |
|---|---|---|---|
| [GitHub Linguist](https://github.com/github-linguist/linguist) | github.com: highlighting, language detection and stats | TextMate | Blocked: needs at least 2,000 `.howl` files on GitHub indexed in the last year, excluding forks (its CONTRIBUTING.md) |
| [Shiki](https://github.com/shikijs/textmate-grammars-themes) (`tm-grammars`) | VitePress, Astro, Nuxt Content, many docs sites | TextMate | Blocked on Linguist: its README asks for a popular language and takes being in Linguist as the marker. Until then a site can [load the grammar itself](https://shiki.style/guide/load-lang) |
| [Giallo](https://github.com/getzola/giallo) | Zola | TextMate | Blocked on Shiki: its built-in grammars are Shiki's `tm-grammars`, so it follows from there. Until then a Zola site loads the grammar itself, as howlscript.io does (`site/zola.toml`) |
| [Pygments](https://pygments.org/) | Sphinx, many Python tools; Chroma (Hugo, Gitea) can convert its lexers | Python lexer | Not started, a hand-written lexer to keep in step with the language |
| [Rouge](https://github.com/rouge-ruby/rouge) | GitLab, Jekyll and GitHub Pages | Ruby lexer | Not started, a hand-written lexer |
| [Chroma](https://github.com/alecthomas/chroma) | Hugo, Gitea | Go or XML lexer, or converted from Pygments | Not started |
| [highlight.js](https://highlightjs.org/) | Many blogs and sites | JS language definition | Not started. New languages go in third-party packages, not the core |
| [Prism](https://prismjs.com/) | Docusaurus, many blogs | JS language definition | Not started |

## Editors

| Editor | Via | Status |
|---|---|---|
| VS Code | The extension in `editors/vscode/` (grammar, language configuration, Markdown injection) | Built, not published: `publisher` in `package.json` is a placeholder until there's a Marketplace publisher |
| VS Code forks (Cursor, VSCodium, ...) | The same extension on Open VSX | Built, not published: needs an Open VSX namespace |
| Sublime Text | The TextMate grammar as a plist `.tmLanguage` or `.sublime-syntax`, on Package Control | Not started |
| Neovim, Helix, Zed, Emacs | tree-sitter, with query files in each editor's repo | Planned, after the tree-sitter grammar |
| Any LSP client | A language server, a rock of its own: errors, warnings, symbols, definitions | Planned |

## Code hosts

| Host | Via | Status |
|---|---|---|
| GitHub | Linguist, above | Blocked on usage |
| GitLab | Rouge, above | Not started |
| Gitea, Forgejo | Chroma, above | Not started |
