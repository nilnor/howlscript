# Howlscript

Howlscript is a concise, indentation-based language that compiles to Lua. It has
implicit returns, local variables by default, classes with properties and inherited
metamethods, comprehensions, destructuring, string interpolation and `with` blocks,
and it uses Lua's values, operators and libraries as they are.

It runs on LuaJIT 2.1 and Lua 5.2 to 5.5. The compiler, the module `howlscript` in
`src/howlscript`, is plain Lua, with a hand-written lexer and a recursive-descent
parser. Howlscript files use the extension `.howl`.

```howl
class Note
  new: (path, tags = {}) =>
    @path = path
    @tags = tags

  get title: => @path:match('[^/]+$')

  tagged: (tag) => [t for t in *@tags if t == tag]

  save: (text) =>
    file = assert(io.open(@path, 'w'))
    file:write(text)
    file:close()

  meta {
    __tostring: => "Note(#{@title})"
  }

count = 0
count += 1
```

More at [howlscript.io](https://howlscript.io).

**[REFERENCE.md](REFERENCE.md) is the authoritative description of the language.**

## Installing

With LuaRocks, from luarocks.org or from a checkout:

```sh
luarocks install howlscript
luarocks make howlscript-scm-1.rockspec
```

That installs the module `howlscript` and the `howlscript` command.

Without LuaRocks, each [release](https://github.com/nilnor/howlscript/releases) has
an archive, `howlscript-<version>.tar.gz` or `.zip`, holding the module in a
`howlscript` directory, with REFERENCE.md. Unpacked into a directory on
`package.path` (with its `?/init.lua` entry), it gives `require('howlscript')`.

## Compiling

```lua
local howlscript = require('howlscript')
-- on failure: nil, the formatted message, and { line, col, len, message }
local lua, err, details = howlscript.to_lua(source, { chunkname = '@file.howl' })
local lua = howlscript.to_lua(source, { target = 'portable' })
local warnings = howlscript.lint(source, { globals = { 'my_global' } })
local f, err = howlscript.loadstring(source, '=name', env)
local f, err = howlscript.loadfile('path/file.howl', env)
howlscript.dofile('path/file.howl', ...)
howlscript.insert_loader()   -- from now on, require finds .howl modules too
howlscript.version           -- '0.5.1'
```

**Targets:** the Lua is for the Lua running the compiler, unless `to_lua` is given a
`target`: `luajit` for any LuaJIT 2.1, `luajit-2026` for LuaJIT 2.1 built since July
2026, `5.2`, `5.3`, `5.4`, `5.5`, or `portable` for Lua that loads on all of them.
An unknown target is an error. REFERENCE.md's Lua versions section has how the Lua
differs.

**Requiring Howlscript:** `insert_loader()` lets `require` load `.howl` modules, which
it then looks for along `package.howlpath` before it looks for Lua ones. Unless it's
set already, `package.howlpath` is set to `package.path` with `.howl` in place of
`.lua`. A module that doesn't compile is an error, as a Lua one with a syntax error
is. `remove_loader()` takes the loader out again. Each returns false when it had
nothing to do.

**Line alignment:** every statement of the Lua starts on the line where it starts
in the source. Code generated for a line already passed shares the current line. So
runtime errors and tracebacks point at the right `.howl` line without any line
mapping.

**Compile errors** are reported as `file:line:col: message`, followed by the source
line and a caret. The column counts characters. `to_lua` also returns the error as a
table, where `col` is a byte column and `len`, when known, the length in bytes of
the token the error is about.

**Generated names** start with `__hs`, a prefix reserved for the compiler.

**Linting:** `howlscript.lint(source, opts)` reports the names worth a second look: a
local nothing reads, a name that no local declares and no known global provides,
which is how a name assigned in a block and read after it shows up, and a parameter
read in its own default or an earlier parameter's, a call whose values a one-line
function drops by ending in an `if` around it, as in `-> if c then f(x)`, and a
subclass's `new` that never calls `super()`. Each
warning is `{ kind, name, line, col, len, message }`, in the order they come in the
source, with the column counting characters, and `name` the name it's about, when
it's about one. A source that doesn't compile has no warnings to
give, and returns the compile error as `to_lua` does. `opts.globals` names globals
that aren't mistakes, and `opts.presets` the sets to take them from: `lua`, by
default, and `busted`.

## The howlscript command

```sh
howlscript compile file.howl            # writes file.lua next to it
howlscript compile -p file.howl         # prints the Lua instead
howlscript compile -e 'f = (a) -> a + 1'
howlscript compile -t 5.4 file.howl     # for Lua 5.4, whichever Lua runs it
howlscript lint file.howl               # the names worth a second look
howlscript run script.howl arg1 arg2    # can require .howl modules
howlscript script.howl arg1 arg2        # the same
howlscript help compile                 # a command's options
howlscript --version
```

`compile` also reads stdin, writes to a file given with `-o`, compiles for the
target given with `-t` (`--target`), and doubles as a syntax check: it exits with 1
if an input doesn't compile. `lint` writes one line per warning, exiting with 1 when
there are any; `-g` (`--globals`) names globals that aren't mistakes, and `--preset`
takes the sets it knows, `lua` and `busted`. `run` runs a file, `-e` code or
stdin, with the arguments in `arg` and `...` as the `lua` command passes them. A file
given instead of a command runs too, so a script starting with
`#!/usr/bin/env howlscript` can be made executable and run directly.

## Converting MoonScript

`howlscript-moon-convert`, a rock of its own, converts MoonScript 0.5.0 to
Howlscript, keeping the source's comments and layout:

```sh
howlscript-moon-convert file.moon        # prints the Howlscript
howlscript-moon-convert -w src/*.moon    # writes each .howl in place of its .moon
```

[Its README](src/howlscript/moon_convert/README.md) has its options, its Lua module,
the rules it follows and how the two languages differ.

## Developing

```sh
scripts/setup-lua                          # builds the Luas into .lua/, with LuaRocks and busted
scripts/run-specs                          # runs the specs under each of them
scripts/run-specs 5.4 spec/lexer_spec.howl # under one, for one file
scripts/site serve                         # serves the website on http://127.0.0.1:1111
scripts/make-release                       # the release archives in dist/, from HEAD
scripts/make-vscode                        # the VS Code extension in dist/
scripts/publish-luarocks                   # the release's rocks on luarocks.org
```

**Releasing:** the version is `version` in `src/howlscript/init.lua`, and each
release has its rockspecs, `howlscript-<version>-1.rockspec` and
`howlscript-moon-convert-<version>-1.rockspec`, for the tag `v<version>`.
`make-release` checks they agree, builds `dist/howlscript-<version>.tar.gz` and
`.zip` from a commit (HEAD by default), and loads them under each Lua from
`setup-lua`. They hold the module's Lua files, REFERENCE.md and LICENSE.md. The
archives go on the GitHub release for the tag.

`publish-luarocks` then puts the release on luarocks.org, `howlscript` first and then
`howlscript-moon-convert`, which depends on it. It checks that the tag is on origin
and holds both rockspecs unchanged, lints them and packs their `.src.rock`s, which is
what makes the tag have to be pushed first: a `.src.rock` holds what the tag points
at. [luarocks.org's account settings](https://luarocks.org/settings/api-keys) issue the
API key, for the account that owns the rocks: give it in `LUAROCKS_API_KEY` for one
run, or once and for all in `~/.luarocks/upload_config.lua`, the file luarocks keeps it
in, holding `key = '<the key>'` and readable by nobody else. `--dry-run` does
everything but upload, and `--force` replaces a revision an earlier upload got wrong.
With the rocks published, `luarocks install howlscript` finds them in luarocks.org's
root manifest, which is what the install pages above tell people to run.

The VS Code extension, in `editors/vscode`, shares the version and uses the site's
grammar, `site/grammars/howl.tmLanguage.json`. `make-vscode` copies the grammar and
LICENSE.md in, checks the extension's version, runs its test with npm and builds
`dist/howlscript-vscode-<version>.vsix` from the checkout; `make-vscode --copy` only
copies them, for trying the extension from its directory. In
`editors/vscode`, `npx vsce publish --packagePath <vsix>` publishes it to the Visual
Studio Marketplace, and `npx ovsx publish <vsix>` to Open VSX.

`setup-lua` builds two LuaJIT 2.1s, one from before LuaJIT got the bitwise operators
in July 2026 (`luajit`) and a later one (`luajit-2026`), and Lua 5.2 to 5.5, each
with its own LuaRocks and the rocks the specs need; it keeps what it built, so it
can be run again after a failed download. The specs are Howlscript, which busted runs through `spec/helper.lua`.

The website, in `site/`, is built with [Zola](https://www.getzola.org), which
`scripts/site` fetches into `.zola/`. Its reference and converting pages are made
from REFERENCE.md and the converter's README, and its manual from the chapters in
`site/manual`, each example given a tab with its Lua, compiled by the checkout's
Howlscript under Lua 5.4 from `setup-lua` and laid out by
[StyLua](https://github.com/JohnnyMorganz/StyLua), fetched into `.stylua/`. The
rest is in `site/content`, and `scripts/site` builds it into `site/public`.
