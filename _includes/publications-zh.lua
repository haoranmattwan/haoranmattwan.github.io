-- Only the Chinese Publications page runs this filter. Both pages use
-- the citations and links in publications.md, entered once in English.
local headings = {
  ["peer-reviewed-articles"] = "期刊论文",
  ["dissertation-thesis"] = "学位论文",
}
local resources = {
  ["Code"] = "分析代码",
  ["Data"] = "研究数据",
  ["Data available on request"] = "可向作者索取数据",
  ["Data availability"] = "数据获取说明",
}
local kirkman = pandoc.Span("Cyrus Kirkman", {lang = "en"})
local authorship = {
  ["Cyrus Kirkman and Haoran Wan share first authorship."] =
    {kirkman, pandoc.Space(), pandoc.Str("与万浩然为共同第一作者。")},
  ["Haoran Wan and Cyrus Kirkman share first authorship."] =
    {pandoc.Str("万浩然与"), pandoc.Space(), kirkman, pandoc.Space(), pandoc.Str("为共同第一作者。")},
}

function Header(h)
  if headings[h.identifier] then
    h.content = {pandoc.Str(headings[h.identifier])}
    return h
  end
end

-- Mark the citation as English for assistive technology. Use its title
-- to distinguish the repeated code and data links for screen readers.
function BulletList(list)
  for _, item in ipairs(list.content) do
    local citation = item[1].content
    local links = citation[#citation]
    local has_links = links.t == "Span" and links.classes:includes("pub-resources")
    if has_links then
      citation:remove()
      local separator = citation[#citation].t
      if separator == "Space" or separator == "SoftBreak" then citation:remove() end
    end
    -- Keep translated authorship notes outside the English citation.
    local note = citation[#citation]
    local translation = note.t == "Span" and note.classes:includes("pub-authorship")
      and authorship[pandoc.utils.stringify(note)]
    if translation then
      citation:remove()
      if citation[#citation].t == "LineBreak" then citation:remove() end
      note.content = {pandoc.Emph(translation)}
    end
    local content = pandoc.Inlines({pandoc.Span(citation, {lang = "en"})})
    if translation then content:extend({pandoc.LineBreak(), note}) end
    if has_links then
      local title
      for _, part in ipairs(citation) do
        if part.t == "Link" then title = pandoc.utils.stringify(part.content) end
      end
      for _, link in ipairs(links.content) do
        if link.t == "Link" then
          local label = resources[pandoc.utils.stringify(link.content)]
          if label then
            link.content = {pandoc.Str(label)}
            link.attributes["aria-label"] = title and (label .. "（" .. title .. "）") or label
          end
        end
      end
      content:extend({pandoc.Space(), links})
    end
    item[1].content = content
  end
  return list
end
