-- Copyright 2026 Nils Nordman
-- License: MIT (see LICENSE.md at the top-level directory of the distribution)
--
-- Makes the manual's pages for the website, run by scripts/site as
--
--   lua make-manual.lua <stylua> <stylua.toml> <output dir> <chapter.md>...
--
-- Each chapter is copied to the output directory, with its Howlscript examples
-- given a Lua tab: each ```howl block at the start of a line becomes a pair of
-- tabs, Howlscript and the Lua it compiles to for Lua 5.4, laid out by StyLua,
-- without the body of the class support classes bring along. A block fenced as
-- ```howl,every-lua gets a tab for each Lua instead, Luas whose Lua is the same as
-- the one before sharing a tab. Blocks showing compile errors (`-- error:`) and
-- blocks fenced as ```howl,no-lua are left alone. Any other block that doesn't
-- compile is an error, naming the chapter and line.

local dir = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = dir .. '/../src/?.lua;' .. dir .. '/../src/?/init.lua;' .. package.path

local howlscript = require('howlscript')

local DEFAULT_TARGETS = {{name = '5.4', label = 'Lua 5.4'}}

-- For ```howl,every-lua blocks, in the order of their tabs
local EVERY_TARGET = {
  {name = 'luajit', label = 'LuaJIT'},
  {name = 'luajit-2026', label = 'LuaJIT 2026'},
  {name = '5.2', label = 'Lua 5.2'},
  {name = '5.3', label = 'Lua 5.3'},
  {name = '5.4', label = 'Lua 5.4'},
  {name = '5.5', label = 'Lua 5.5'},
}

local stylua, config, out_dir = arg[1], arg[2], arg[3]

local function fail(msg)
  io.stderr:write('make-manual: ', msg, '\n')
  os.exit(1)
end

local function read(path)
  local f = assert(io.open(path, 'rb'))
  local text = f:read('*a')
  f:close()
  return text
end

local function write(path, text)
  local f = assert(io.open(path, 'wb'))
  f:write(text)
  f:close()
end

local function lines_of(text)
  local lines = {}
  for line in (text .. '\n'):gmatch('([^\n]*)\n') do
    lines[#lines + 1] = line
  end
  if lines[#lines] == '' then lines[#lines] = nil end
  return lines
end

-- The compiled Lua keeps each statement on its source line, so a source line that
-- compiles to nothing, like a table's closing brace, leaves an empty line. Those go,
-- so that only the source's own blank lines separate statements. Not in a block with
-- a long string, which can hold empty lines of its own.
local function drop_padding(lua, source)
  if source:find('[[', 1, true) then return lua end
  local src_lines = lines_of(source)
  local kept = {}
  for nr, line in ipairs(lines_of(lua)) do
    if line:find('%S') or not (src_lines[nr] or ''):find('%S') then
      kept[#kept + 1] = line
    end
  end
  return table.concat(kept, '\n') .. '\n'
end

-- Splits a chapter into parts: plain text, and the examples to give Lua tabs
local function parse(path)
  local parts, text = {}, {}
  local lines = lines_of(read(path))
  local i = 1
  while i <= #lines do
    local line = lines[i]
    local info = line:match('^```howl(.*)$')
    if info then
      local first, body = i, {}
      i = i + 1
      while lines[i] and lines[i] ~= '```' do
        body[#body + 1] = lines[i]
        i = i + 1
      end
      if not lines[i] then fail(path .. ':' .. first .. ': unclosed ```howl block') end
      local source = table.concat(body, '\n') .. '\n'
      if info == ',no-lua' then
        text[#text + 1] = '```howl\n' .. source .. '```'
      elseif info ~= '' and info ~= ',every-lua' then
        fail(path .. ':' .. first .. ": unknown fence '```howl" .. info .. "'")
      elseif source:find('%-%- error:') then
        text[#text + 1] = line .. '\n' .. source .. '```'
      else
        parts[#parts + 1] = table.concat(text, '\n')
        text = {}
        parts[#parts + 1] = {
          source = source,
          line = first + 1,
          targets = info == ',every-lua' and EVERY_TARGET or DEFAULT_TARGETS,
        }
      end
    else
      text[#text + 1] = line
    end
    i = i + 1
  end
  parts[#parts + 1] = table.concat(text, '\n') .. '\n'
  return parts
end

-- A class with a parent, properties or metamethods brings Howlscript's runtime
-- support for classes along, some 150 lines prepended to the Lua, which would bury
-- the example's own. Its body is left out, which StyLua's layout makes easy to find:
-- `local __hs_setup`, `do`, and an `end` at the start of a line
local function elide_class_support(lua)
  local head, body, rest = lua:match('^(local __hs_setup\ndo\n)(.-\n)(end\n.*)$')
  if not head then return lua end
  local _, lines = body:gsub('\n', '')
  return head .. "  -- Howlscript's support for classes, " .. lines ..
    ' lines left out here\n' .. rest
end

local function shell_quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

-- The label of a tab shared by several Luas: "Lua 5.3 to 5.5" for a run of Lua 5s,
-- or else the labels listed
local function group_label(group)
  local first, last = group[1].label, group[#group].label
  if #group == 1 then return first end
  if first:find('^Lua 5%.') and last:find('^Lua 5%.') then
    return first .. ' to ' .. last:sub(5)
  end
  local labels = {}
  for i, target in ipairs(group) do labels[i] = target.label end
  return table.concat(labels, ', ')
end

local chapters, files = {}, {}
local tmp = os.tmpname()

for n = 4, #arg do
  local path = arg[n]
  local parts = parse(path)
  for _, part in ipairs(parts) do
    if type(part) == 'table' then
      -- Each tab has its Lua and the targets giving it, adjacent ones sharing a tab
      part.tabs = {}
      local previous
      for _, target in ipairs(part.targets) do
        local lua, err = howlscript.to_lua(part.source, {target = target.name})
        if not lua then
          -- the message starts with the block's line, which becomes the chapter's
          local line, rest = err:match('^[^:]*:(%d+):(.*)$')
          fail(path .. ':' .. (line and part.line + line - 1 or part.line) .. ':' ..
            (#part.targets > 1 and ' (target ' .. target.name .. ')' or '') .. (rest or err))
        end
        lua = drop_padding(lua, part.source)
        if lua == previous then
          table.insert(part.tabs[#part.tabs].targets, target)
        else
          local file = tmp .. '-' .. (#files + 1) .. '.lua'
          write(file, lua)
          files[#files + 1] = file
          part.tabs[#part.tabs + 1] = {file = file, targets = {target}}
          previous = lua
        end
      end
    end
  end
  chapters[#chapters + 1] = {path = path, parts = parts}
end

if #files > 0 then
  local quoted = {}
  for i, file in ipairs(files) do quoted[i] = shell_quote(file) end
  local cmd = shell_quote(stylua) .. ' --config-path ' .. shell_quote(config) .. ' ' ..
    table.concat(quoted, ' ')
  local ok = os.execute(cmd)
  if ok ~= true and ok ~= 0 then fail('StyLua failed on the compiled examples') end
end

for _, chapter in ipairs(chapters) do
  local out, tabs = {}, 0
  for _, part in ipairs(chapter.parts) do
    if type(part) == 'string' then
      out[#out + 1] = part
    else
      tabs = tabs + 1
      local id = 'code-' .. tabs
      -- Tabs without JavaScript: radio buttons and labels before the blocks, so the
      -- CSS can show the block of the checked one
      local html = {
        '<div class="code-tabs">',
        '<input type="radio" name="' .. id .. '" id="' .. id .. '-howl" checked>' ..
          '<label for="' .. id .. '-howl">Howlscript</label>',
      }
      local blocks = {'```howl\n' .. part.source .. '```'}
      for i, tab in ipairs(part.tabs) do
        -- `-lua` for a single Lua tab, numbered for several
        local tab_id = id .. '-lua' .. (#part.tabs > 1 and '-' .. i or '')
        html[#html + 1] = '<input type="radio" name="' .. id .. '" id="' .. tab_id .. '">' ..
          '<label for="' .. tab_id .. '">' .. group_label(tab.targets) .. '</label>'
        blocks[#blocks + 1] = '```lua\n' .. elide_class_support(read(tab.file)) .. '```'
        os.remove(tab.file)
      end
      out[#out + 1] = table.concat(html, '\n') .. '\n\n' ..
        table.concat(blocks, '\n\n') .. '\n\n' ..
        '</div>\n' -- and an empty line, or a line right after it would belong to the HTML
    end
  end
  local name = chapter.path:match('[^/]*$')
  write(out_dir .. '/' .. name, table.concat(out, '\n'))
end
os.remove(tmp)
