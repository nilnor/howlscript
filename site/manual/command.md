+++
title = "The howlscript command"
description = "Compiling and running Howlscript from the terminal."
weight = 80
+++

The `howlscript` command compiles, lints and runs Howlscript. It has three commands,
`compile`, `lint` and `run`, and `howlscript help <command>` lists a command's
options. `howlscript --version` shows the version.

## Compiling

```sh
howlscript compile file.howl              # writes file.lua next to it
howlscript compile src/*.howl             # each file.howl to its file.lua
howlscript compile -p file.howl           # prints the Lua instead
howlscript compile -o out.lua file.howl   # writes it to out.lua
howlscript compile -e 'f = (a) -> a + 1'  # prints the Lua for a snippet
howlscript compile < file.howl            # reads stdin, printing the Lua
```

- **`-p`, `--print`** prints the Lua instead of writing files. With several inputs,
  a comment line naming each comes before its Lua.
- **`-o`, `--output <file>`** writes the Lua to `<file>`, for a single input.
- **`-e`, `--eval <code>`** compiles the code given, printing its Lua. Stdin, given as
  `-` or by giving no inputs at all, is printed too.
- **`-t`, `--target <lua>`** compiles for another Lua than the one running the
  command: `luajit` for any LuaJIT 2.1, `luajit-2026` for LuaJIT 2.1 built since
  July 2026, `5.2`, `5.3`, `5.4`, `5.5`, or `portable` for Lua that loads on all of
  them.

It exits with 1 if an input doesn't compile, after printing the error, so it doubles
as a syntax check.

## Which Lua the Lua is for

Howlscript adapts the Lua it writes to the Lua it runs on, where Luas differ in ways
that would change what the code means. So by default, the compiled Lua is for the
Lua running `howlscript`, and may not load on another. When the Lua will run
elsewhere, name it with `-t`:

```sh
howlscript compile -t luajit plugin.howl     # for LuaJIT, whichever Lua compiles it
howlscript compile -t portable lib.howl      # for any of them
```

[Lua versions](@/manual/lua-versions.md) goes through what differs between them,
feature by feature.

## Linting

```sh
howlscript lint file.howl                    # the names worth a second look
howlscript lint src/*.howl                   # each file in turn
howlscript lint -e 'x = 1'                   # a snippet
howlscript lint --preset lua,busted spec/*.howl
```

It reports these, one line per warning as `file:line:col: message`:

- **a local nothing reads**, as `unused local 'x'`, `unused parameter 'x'` or
  `unused loop variable 'x'`. A local assigned but never read is one too, and `_` is
  left alone, as it stands for a value nothing uses. So is a `self` written as the
  first of several parameters, as in `on_line: (self, line) -> print(line)`, since it
  is only there to take the arguments after it; a lone `self` is reported.
- **a name that is neither a local nor a known global**, as `unknown global 'x'`.
  Since assigning a name that isn't a visible local declares a local, a global is
  only ever read here, so this is how a name assigned in a block and read after it
  shows up: the read is of a global, and the warning says where the local ended. A
  function reading a name before the assignment that declares it shows up the same
  way, and the warning says where that is.
- **a parameter read in a default** of its own or of an earlier parameter, as in
  `(a = b, b = 1) ->`, where it's still the argument passed, before its own default
  applies.
- **a call dropped by a one-line function** ending in an `if` or `unless` around it,
  as in `(x) -> if x then tostring(x)`, which returns nothing, as any function ending
  in an `if` does. The call is only made, while `(x) -> tostring(x) if x` would
  return its value. A function with a block may end in an `if` for its effects, so
  only the one-line form is reported.
- **a `new` that never calls `super()`** in a class that extends another, so the
  parent's `new` doesn't run. It isn't reported when the parent is in the same file
  and is known to have no `new`.

```howl
count = ->
  do
    total = 0
  total          -- reads a global, not the total above
```

- **`-e`, `--eval <code>`** lints the code given. Stdin, given as `-`, is linted too.
- **`-g`, `--globals <list>`** names, comma-separated, names that are globals rather
  than mistakes.
- **`--preset <list>`** takes the sets of known globals to allow, comma-separated:
  `lua`, the globals of the Luas Howlscript supports, by default, and `busted`, the
  globals its specs run with.

It exits with 1 when a file doesn't compile or has warnings. A file that doesn't
compile gets no warnings, as the compiler stops at its first error.

## Running

```sh
howlscript run script.howl arg1 arg2     # runs a file
howlscript run -e 'print(1 + 2)'         # runs a snippet
howlscript run - < script.howl           # runs stdin
howlscript script.howl arg1 arg2         # a file instead of a command runs it
```

The arguments are in `arg`, with the file in `arg[0]`, and are passed as `...`, as
the `lua` command passes them. The script can `require` `.howl` modules as well as
Lua ones. An error when it runs is printed with its traceback, and makes the command
exit with 1.

A script can be run directly, as a Lua script can, when its first line names the
command. Howlscript skips a first line starting with `#!`:

```howl
#!/usr/bin/env howlscript
print("Hello, #{arg[1]}")
```

```sh
chmod +x hello.howl
./hello.howl world                       # Hello, world
```
