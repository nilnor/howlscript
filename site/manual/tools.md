+++
title = "Tool support"
description = "Highlighting Howlscript on your own site, and checking it as you type."
weight = 90
aliases = ["/manual/editors/"]
+++

What tools can use to support Howlscript: its grammar, for highlighting it, and the
command and functions that check it as you type. Editor plugins built on them are
still to come.

## Highlighting on your own site

Howlscript has a TextMate grammar,
[`howl.tmLanguage.json`](https://github.com/nilnor/howlscript/blob/main/site/grammars/howl.tmLanguage.json),
the one highlighting this site. Highlighters that read TextMate grammars don't ship
it yet, but most can load it from your site's files: download it, and the language
is named `howl`, so code blocks are fenced with `` ```howl ``.

In [Zola](https://www.getzola.org/), 0.22 or later, put it in your site's directory
and list it in `zola.toml`:

```toml
[markdown.highlighting]
extra_grammars = ["grammars/howl.tmLanguage.json"]
```

In [Shiki](https://shiki.style/), which VitePress, Astro and many other site
generators use, pass it to the highlighter with the languages it has built in:

```js
import fs from 'node:fs'
import { createHighlighter } from 'shiki'

const howl = JSON.parse(fs.readFileSync('howl.tmLanguage.json', 'utf8'))
const highlighter = await createHighlighter({
  langs: [howl],
  themes: ['github-light'],
})

const html = highlighter.codeToHtml(code, { lang: 'howl', theme: 'github-light' })
```

Site generators built on Shiki take the same grammar object in their own settings,
such as `markdown.languages` in VitePress and `markdown.shikiConfig.langs` in Astro.

## Checking as you type

Tools that check Howlscript as you type can run
[`howlscript lint`](@/manual/command.md#linting), which reports both kinds of
problem and exits with 1 when there's either:

- **A compile error** goes to stderr as `file:line:col: message`, followed by the
  source line and a `^` under the column.
- **Warnings** go to stdout, one per line as `file:line:col: message`, with the
  column counting characters.

`-` lints stdin, so an editor can pass the text it has open without saving it.

From Lua, [`howlscript.lint`](@/manual/from-lua.md#linting) returns the warnings as
tables, or, when the source doesn't compile, `nil`, the error and its position as a
table.
