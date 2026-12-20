// Quarto shares a navbar across languages. Keep the links static so they
// work before JavaScript loads, including when viewing a page offline.
const labels: Record<string, string> = {
  "index.html": "首页",
  "research.html": "研究方向",
  "publications.html": "学术论文",
  "lab.html": "实验室",
  "cv.html": "个人简历",
};
const translated = new Set(
  [...Deno.readDirSync("zh")].filter(f => f.isFile && f.name.endsWith(".qmd"))
    .map(f => f.name.replace(/\.qmd$/, ".html"))
);

function switcher(page: string, zh: boolean) {
  const lang = zh ? "en" : "zh-Hans";
  const href = (zh ? "../" : "zh/") + page;
  const label = zh ? "English" : "中文";
  return `<a class="language-switch" href="${href}" lang="${lang}" hreflang="${lang}">${label}</a>`;
}

for (const file of (Deno.env.get("QUARTO_PROJECT_OUTPUT_FILES") ?? "").split("\n")) {
  const parts = file.replaceAll("\\", "/").split("/");
  const page = parts.at(-1)!;
  if (!translated.has(page)) continue;
  const zh = parts.at(-2) === "zh";
  let html = Deno.readTextFileSync(file);
  if (html.includes('class="language-switch"')) continue;
  const menu = html.match(/<ul class="navbar-nav[^"]*">[\s\S]*?<\/ul>/)?.[0];
  const search = html.match(/[ \t]*<div id="quarto-search"[^>]*><\/div>(?:\r?\n)?/)?.[0];
  const endMenu = "</div> <!-- /navcollapse -->";
  if (!menu || !search || !html.includes(endMenu)) {
    throw new Error(`Cannot locate the navigation and search controls in ${file}`);
  }

  let nav = menu;
  if (zh) {
    nav = menu.replace(/<a class="nav-link" href="\.\.\/([^"]+)">\s*<span class="menu-text">[^<]+<\/span><\/a>/g,
      (link, target) => {
        if (!(target in labels)) return link;
        const local = translated.has(target);
        const state = target === page ? 'class="nav-link active" aria-current="page"' : 'class="nav-link"';
        const lang = local ? '' : ' hreflang="en" title="英文"';
        return `<a ${state} href="${local ? "./" : "../"}${target}"${lang}><span class="menu-text">${labels[target]}</span></a>`;
      });
    if (!nav.includes('aria-current="page"')) throw new Error(`Missing Chinese nav link for ${file}`);
    html = html
      .replace('class="navbar-brand" href="../index.html"', 'class="navbar-brand" href="./index.html"')
      .replace('<span class="navbar-title">Behavioral Economics Laboratory</span>',
               '<span class="navbar-title">行为经济学实验室</span>')
      .replace('src="assets/dku-logo.png" alt="Duke Kunshan University"',
               'src="../assets/dku-logo.png" alt="昆山杜克大学"')
      .replace('<meta property="og:site_name" content="Haoran (Matt) Wan">',
               '<meta property="og:site_name" content="万浩然">')
      .replace(/© (\d{4}) Haoran Wan/, '© $1 万浩然');
  }
  // Search follows the page list inside the collapsible area. The language
  // link stays in the header at every width, independent of the menu.
  html = html
    // Keep the disclosure button's native role for screen readers.
    .replace('aria-controls="navbarCollapse" role="menu"', 'aria-controls="navbarCollapse"')
    .replace(search, "")
    .replace(menu, nav + "\n" + search.trim())
    .replace(endMenu, endMenu + "\n" + switcher(page, zh));
  Deno.writeTextFileSync(file, html);
}
