-- show-code filter: adds a "View code" button to marked slides, opening an
-- overlay with the markdown that built them, ready to copy.
--
-- Two ways to mark what to show:
--   ## Slide title {.show-code}   -> the whole slide's source (heading included)
--   ::: {.show-code} ... :::      -> just what's inside the div; the div itself
--                                    is removed, so the slide's layout is unchanged
-- Several marked divs on one slide are combined into one button (show-code.js).
--
-- The source shown is the original .qmd text, not the parsed document, so it
-- matches what the author wrote exactly (attribute order, comments, cell
-- options like `#| echo: false`, include shortcodes inside code blocks...).
-- Pandoc doesn't record where each element came from in the source, so this
-- filter re-reads the input file, splices in `{{< include >}}`d files the same
-- way Quarto does, and pairs the Nth marked div/heading in the text with the
-- Nth one in the document.

local function warn(msg)
  io.stderr:write("show-code warning: " .. msg .. "\n")
end

local function read_lines(path)
  local f = io.open(path, "r")
  if not f then
    return nil
  end
  local text = f:read("a")
  f:close()
  local lines = {}
  for line in (text:gsub("\r\n", "\n") .. "\n"):gmatch("(.-)\n") do
    table.insert(lines, line)
  end
  return lines
end

local function dirname(path)
  return path:match("^(.*)[/\\]") or "."
end

-- A ``` or ~~~ fence of 3+ characters opens a code block; it's closed by a
-- line of the same character, at least as long, with nothing after it.
local function fence_open(line)
  local run = line:match("^%s*(`+)") or line:match("^%s*(~+)")
  if run and #run >= 3 then
    return run:sub(1, 1), #run
  end
end

local function fence_closes(line, char, len)
  local run = line:match("^%s*(" .. char .. "+)%s*$")
  return run ~= nil and #run >= len
end

-- Expands `{{< include path >}}` lines (outside code blocks) relative to the
-- including file, and drops each file's YAML front matter (its `#` comments
-- would otherwise look like headings).
local function expand(path, out, depth)
  if depth > 20 then
    warn("includes nested too deeply at " .. path)
    return
  end
  local lines = read_lines(path)
  if not lines then
    warn("could not read " .. path)
    return
  end
  local first = 1
  if lines[1] and lines[1]:match("^%-%-%-%s*$") then
    for i = 2, #lines do
      if lines[i]:match("^%-%-%-%s*$") or lines[i]:match("^%.%.%.%s*$") then
        first = i + 1
        break
      end
    end
  end
  local char, len
  for i = first, #lines do
    local line = lines[i]
    if char then
      if fence_closes(line, char, len) then
        char = nil
      end
      table.insert(out, line)
    else
      local c, l = fence_open(line)
      local include = line:match("^%s*{{<%s*include%s+(.-)%s*>}}%s*$")
      if c then
        char, len = c, l
        table.insert(out, line)
      elseif include then
        include = include:gsub('^["\']', ""):gsub('["\']$', "")
        expand(dirname(path) .. "/" .. include, out, depth + 1)
      else
        table.insert(out, line)
      end
    end
  end
end

local function has_show_code(text)
  return text:find("%.show%-code%f[^%w_%-]") ~= nil
end

-- A heading's attributes are the {...} block at the very end of the line.
-- Only that block counts: `.show-code` written in the title itself (e.g. in
-- inline code) is just text.
local function heading_attrs(line)
  return line:match("(%b{})%s*$")
end

local function heading_has_show_code(line)
  local attrs = heading_attrs(line)
  return attrs ~= nil and has_show_code(attrs)
end

-- Per-overlay styling attributes, read from marked headings and divs and
-- never shown in the overlay's code.
local STYLE_ATTRS = { "show-code-class", "show-code-style" }

local function remove_attr(attrs, name)
  local key = "%s*" .. name:gsub("%-", "%%-") .. "%s*=%s*"
  for _, value in ipairs({ '"[^"]*"', "'[^']*'", "[^%s}]+" }) do
    attrs = attrs:gsub(key .. value, "")
  end
  return attrs
end

-- Removes `.show-code` (and the styling attributes) from a heading's
-- attribute block, dropping the block entirely if nothing else is left in it.
local function clean_heading(line)
  local suffix = line:match("%b{}%s*$")
  local title = line:sub(1, #line - #suffix)
  local attrs = suffix:gsub("%s*%.show%-code%f[^%w_%-]", "")
  for _, name in ipairs(STYLE_ATTRS) do
    attrs = remove_attr(attrs, name)
  end
  attrs = attrs:gsub("{%s+", "{"):gsub("%s+}", "}"):gsub("%s+$", "")
  if attrs == "{}" then
    return (title:gsub("%s+$", ""))
  end
  return title .. attrs
end

local function trim_blank_lines(lines, first, last)
  while first <= last and lines[first]:match("^%s*$") do
    first = first + 1
  end
  while last >= first and lines[last]:match("^%s*$") do
    last = last - 1
  end
  local out = {}
  for i = first, last do
    table.insert(out, lines[i])
  end
  return table.concat(out, "\n")
end

-- Finds the source text of every `.show-code` div and heading, in document
-- order. Skips code blocks and HTML comments, which pandoc doesn't parse as
-- divs or headings either.
local function collect_sources(lines)
  local divs, headings, all_headings = {}, {}, {}
  local stack = {}
  local char, len
  local in_comment = false
  for i, line in ipairs(lines) do
    if char then
      if fence_closes(line, char, len) then
        char = nil
      end
    elseif in_comment then
      if line:find("-->", 1, true) then
        in_comment = false
      end
    else
      local c, l = fence_open(line)
      local comment_start = line:find("<!--", 1, true)
      if c then
        char, len = c, l
      elseif comment_start and not line:find("-->", comment_start + 4, true) then
        in_comment = true
      else
        local hashes = line:match("^(#+)%s") or line:match("^(#+)$")
        local colons, rest = line:match("^%s*(:::+)%s*(.-)%s*$")
        if hashes then
          local heading = { level = #hashes, line = i, show = heading_has_show_code(line) }
          table.insert(all_headings, heading)
        elseif colons then
          rest = rest:gsub("%s*:*$", "")
          if rest == "" then
            local open = table.remove(stack)
            if open and open.show then
              table.insert(divs, { first = open.line + 1, last = i - 1 })
            end
          else
            -- `::: show-code` (a bare class name) is also valid pandoc
            local show = rest == "show-code" or has_show_code(rest)
            table.insert(stack, { line = i, show = show })
          end
        end
      end
    end
  end

  -- Divs were recorded as they closed; put them back in opening order.
  table.sort(divs, function(a, b) return a.first < b.first end)
  local div_sources = {}
  for _, d in ipairs(divs) do
    table.insert(div_sources, trim_blank_lines(lines, d.first, d.last))
  end

  -- A marked heading's slide runs until the next heading of the same or a
  -- higher level.
  for n, h in ipairs(all_headings) do
    if h.show then
      local last = #lines
      for m = n + 1, #all_headings do
        if all_headings[m].level <= h.level then
          last = all_headings[m].line - 1
          break
        end
      end
      local slide = { clean_heading(lines[h.line]) }
      for i = h.line + 1, last do
        table.insert(slide, lines[i])
      end
      table.insert(headings, trim_blank_lines(slide, 1, #slide))
    end
  end

  return div_sources, headings
end

local function escape_attr(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

-- Deck-wide styling from the document header:
--   show-code:
--     class: light
--     style: "--show-code-font-size: 18px"
local deck_style = { class = "", style = "" }

local function read_deck_style(meta)
  local opts = meta["show-code"]
  if type(opts) ~= "table" then
    return
  end
  for key in pairs(deck_style) do
    if opts[key] ~= nil then
      deck_style[key] = pandoc.utils.stringify(opts[key])
    end
  end
end

-- An element's own `show-code-class` / `show-code-style` replace the
-- deck-wide value of the same kind.
local function overlay_style(el)
  return {
    class = el.attributes["show-code-class"] or deck_style.class,
    style = el.attributes["show-code-style"] or deck_style.style,
  }
end

local function strip_style_attrs(el)
  for _, name in ipairs(STYLE_ATTRS) do
    el.attributes[name] = nil
  end
end

local function button(source, style)
  local extra = ""
  if style.class ~= "" then
    extra = extra .. string.format(' data-class="%s"', escape_attr(style.class))
  end
  if style.style ~= "" then
    extra = extra .. string.format(' data-style="%s"', escape_attr(style.style))
  end
  return pandoc.RawBlock("html", string.format(
    '<button type="button" class="show-code-btn" data-code="%s"%s '
      .. 'title="View and copy the code for this slide">&lt;/&gt; View code</button>',
    escape_attr(source), extra))
end

function Pandoc(doc)
  -- The button and overlay are styled for reveal.js slides only. Elsewhere,
  -- just remove the markers, so the same document can still be rendered to
  -- other formats.
  if not quarto.doc.is_format("revealjs") then
    return doc:walk({
      Div = function(el)
        if el.classes:includes("show-code") then
          return el.content
        end
      end,
      Header = function(el)
        if el.classes:includes("show-code") then
          el.classes = el.classes:filter(function(c) return c ~= "show-code" end)
          strip_style_attrs(el)
          return el
        end
      end,
    })
  end

  read_deck_style(doc.meta)
  local lines = {}
  expand(quarto.doc.input_file, lines, 0)
  local div_sources, heading_sources = collect_sources(lines)
  local div_count, heading_count = 0, 0

  doc = doc:walk({
    Div = function(el)
      if not el.classes:includes("show-code") then
        return nil
      end
      div_count = div_count + 1
      local blocks = pandoc.Blocks({})
      if div_sources[div_count] then
        blocks:insert(button(div_sources[div_count], overlay_style(el)))
      end
      blocks:extend(el.content)
      return blocks
    end,
    Header = function(el)
      if not el.classes:includes("show-code") then
        return nil
      end
      heading_count = heading_count + 1
      el.classes = el.classes:filter(function(c) return c ~= "show-code" end)
      local style = overlay_style(el)
      strip_style_attrs(el)
      if heading_sources[heading_count] then
        return { el, button(heading_sources[heading_count], style) }
      end
      return el
    end,
  })

  if div_count ~= #div_sources or heading_count ~= #heading_sources then
    warn(string.format(
      "found %d .show-code divs and %d headings in the document but %d and %d "
        .. "in the source text -- some buttons may show the wrong code",
      div_count, heading_count, #div_sources, #heading_sources))
  end

  quarto.doc.add_html_dependency({
    name = "show-code",
    version = "1.1.0",
    scripts = { "show-code.js" },
    stylesheets = { "show-code.css" },
  })
  return doc
end
