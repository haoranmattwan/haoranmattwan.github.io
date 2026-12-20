// Simple numbering for non-book documents
#let equation-numbering = "(1)"
#let callout-numbering = "1"
#let subfloat-numbering(n-super, subfloat-idx) = {
  numbering("1a", n-super, subfloat-idx)
}

// Theorem configuration for theorion
// Simple numbering for non-book documents (no heading inheritance)
#let theorem-inherited-levels = 0

// Theorem numbering format (can be overridden by extensions for appendix support)
// This function returns the numbering pattern to use
#let theorem-numbering(loc) = "1.1"

// Default theorem render function
#let theorem-render(prefix: none, title: "", full-title: auto, body) = {
  if full-title != "" and full-title != auto and full-title != none {
    strong[#full-title.]
    h(0.5em)
  }
  body
}
// Some definitions presupposed by pandoc's typst output.
#let content-to-string(content) = {
  if content.has("text") {
    content.text
  } else if content.has("children") {
    content.children.map(content-to-string).join("")
  } else if content.has("body") {
    content-to-string(content.body)
  } else if content == [ ] {
    " "
  }
}

#let horizontalrule = line(start: (25%,0%), end: (75%,0%))

#let endnote(num, contents) = [
  #stack(dir: ltr, spacing: 3pt, super[#num], contents)
]

#show terms.item: it => block(breakable: false)[
  #text(weight: "bold")[#it.term]
  #block(inset: (left: 1.5em, top: -0.4em))[#it.description]
]

// Some quarto-specific definitions.

#show raw.where(block: true): set block(
    fill: luma(230),
    width: 100%,
    inset: 8pt,
    radius: 2pt
  )

#let block_with_new_content(old_block, new_content) = {
  let fields = old_block.fields()
  let _ = fields.remove("body")
  if fields.at("below", default: none) != none {
    // TODO: this is a hack because below is a "synthesized element"
    // according to the experts in the typst discord...
    fields.below = fields.below.abs
  }
  block.with(..fields)(new_content)
}

#let empty(v) = {
  if type(v) == str {
    // two dollar signs here because we're technically inside
    // a Pandoc template :grimace:
    v.matches(regex("^\\s*$")).at(0, default: none) != none
  } else if type(v) == content {
    if v.at("text", default: none) != none {
      return empty(v.text)
    }
    for child in v.at("children", default: ()) {
      if not empty(child) {
        return false
      }
    }
    return true
  }

}

// Subfloats
// This is a technique that we adapted from https://github.com/tingerrr/subpar/
#let quartosubfloatcounter = counter("quartosubfloatcounter")

#let quarto_super(
  kind: str,
  caption: none,
  label: none,
  supplement: str,
  position: none,
  subcapnumbering: "(a)",
  body,
) = {
  context {
    let figcounter = counter(figure.where(kind: kind))
    let n-super = figcounter.get().first() + 1
    set figure.caption(position: position)
    [#figure(
      kind: kind,
      supplement: supplement,
      caption: caption,
      {
        show figure.where(kind: kind): set figure(numbering: _ => {
          let subfloat-idx = quartosubfloatcounter.get().first() + 1
          subfloat-numbering(n-super, subfloat-idx)
        })
        show figure.where(kind: kind): set figure.caption(position: position)

        show figure: it => {
          let num = numbering(subcapnumbering, n-super, quartosubfloatcounter.get().first() + 1)
          show figure.caption: it => block({
            num.slice(2) // I don't understand why the numbering contains output that it really shouldn't, but this fixes it shrug?
            [ ]
            it.body
          })

          quartosubfloatcounter.step()
          it
          counter(figure.where(kind: it.kind)).update(n => n - 1)
        }

        quartosubfloatcounter.update(0)
        body
      }
    )#label]
  }
}

// callout rendering
// this is a figure show rule because callouts are crossreferenceable
#show figure: it => {
  if type(it.kind) != str {
    return it
  }
  let kind_match = it.kind.matches(regex("^quarto-callout-(.*)")).at(0, default: none)
  if kind_match == none {
    return it
  }
  let kind = kind_match.captures.at(0, default: "other")
  kind = upper(kind.first()) + kind.slice(1)
  // now we pull apart the callout and reassemble it with the crossref name and counter

  // when we cleanup pandoc's emitted code to avoid spaces this will have to change
  let old_callout = it.body.children.at(1).body.children.at(1)
  let old_title_block = old_callout.body.children.at(0)
  let children = old_title_block.body.body.children
  let old_title = if children.len() == 1 {
    children.at(0)  // no icon: title at index 0
  } else {
    children.at(1)  // with icon: title at index 1
  }

  // TODO use custom separator if available
  // Use the figure's counter display which handles chapter-based numbering
  // (when numbering is a function that includes the heading counter)
  let callout_num = it.counter.display(it.numbering)
  let new_title = if empty(old_title) {
    [#kind #callout_num]
  } else {
    [#kind #callout_num: #old_title]
  }

  let new_title_block = block_with_new_content(
    old_title_block,
    block_with_new_content(
      old_title_block.body,
      if children.len() == 1 {
        new_title  // no icon: just the title
      } else {
        children.at(0) + new_title  // with icon: preserve icon block + new title
      }))

  align(left, block_with_new_content(old_callout,
    block(below: 0pt, new_title_block) +
    old_callout.body.children.at(1)))
}

// 2023-10-09: #fa-icon("fa-info") is not working, so we'll eval "#fa-info()" instead
#let callout(body: [], title: "Callout", background_color: rgb("#dddddd"), icon: none, icon_color: black, body_background_color: white) = {
  block(
    breakable: false, 
    fill: background_color, 
    stroke: (paint: icon_color, thickness: 0.5pt, cap: "round"), 
    width: 100%, 
    radius: 2pt,
    block(
      inset: 1pt,
      width: 100%, 
      below: 0pt, 
      block(
        fill: background_color,
        width: 100%,
        inset: 8pt)[#if icon != none [#text(icon_color, weight: 900)[#icon] ]#title]) +
      if(body != []){
        block(
          inset: 1pt, 
          width: 100%, 
          block(fill: body_background_color, width: 100%, inset: 8pt, body))
      }
    )
}




#let article(
  title: none,
  subtitle: none,
  authors: none,
  keywords: (),
  date: none,
  abstract-title: none,
  abstract: none,
  thanks: none,
  cols: 1,
  lang: "en",
  region: "US",
  font: none,
  fontsize: 11pt,
  title-size: 1.5em,
  subtitle-size: 1.25em,
  heading-family: none,
  heading-weight: "bold",
  heading-style: "normal",
  heading-color: black,
  heading-line-height: 0.65em,
  mathfont: none,
  codefont: none,
  linestretch: 1,
  sectionnumbering: none,
  linkcolor: none,
  citecolor: none,
  filecolor: none,
  toc: false,
  toc_title: none,
  toc_depth: none,
  toc_indent: 1.5em,
  doc,
) = {
  // Set document metadata for PDF accessibility
  set document(title: title, keywords: keywords)
  set document(
    author: authors.map(author => content-to-string(author.name)).join(", ", last: " & "),
  ) if authors != none and authors != ()
  set par(
    justify: true,
    leading: linestretch * 0.65em
  )
  set text(lang: lang,
           region: region,
           size: fontsize)
  set text(font: font) if font != none
  show math.equation: set text(font: mathfont) if mathfont != none
  show raw: set text(font: codefont) if codefont != none

  set heading(numbering: sectionnumbering)

  show link: set text(fill: rgb(content-to-string(linkcolor))) if linkcolor != none
  show ref: set text(fill: rgb(content-to-string(citecolor))) if citecolor != none
  show link: this => {
    if filecolor != none and type(this.dest) == label {
      text(this, fill: rgb(content-to-string(filecolor)))
    } else {
      text(this)
    }
   }

  let has-title-block = title != none or (authors != none and authors != ()) or date != none or abstract != none
  if has-title-block {
    place(
      top,
      float: true,
      scope: "parent",
      clearance: 4mm,
      block(below: 1em, width: 100%)[

        #if title != none {
          align(center, block(inset: 2em)[
            #set par(leading: heading-line-height) if heading-line-height != none
            #set text(font: heading-family) if heading-family != none
            #set text(weight: heading-weight)
            #set text(style: heading-style) if heading-style != "normal"
            #set text(fill: heading-color) if heading-color != black

            #text(size: title-size)[#title #if thanks != none {
              footnote(thanks, numbering: "*")
              counter(footnote).update(n => n - 1)
            }]
            #(if subtitle != none {
              parbreak()
              text(size: subtitle-size)[#subtitle]
            })
          ])
        }

        #if authors != none and authors != () {
          let count = authors.len()
          let ncols = calc.min(count, 3)
          grid(
            columns: (1fr,) * ncols,
            row-gutter: 1.5em,
            ..authors.map(author =>
                align(center)[
                  #author.name \
                  #author.affiliation \
                  #author.email
                ]
            )
          )
        }

        #if date != none {
          align(center)[#block(inset: 1em)[
            #date
          ]]
        }

        #if abstract != none {
          block(inset: 2em)[
          #text(weight: "semibold")[#abstract-title] #h(1em) #abstract
          ]
        }
      ]
    )
  }

  if toc {
    let title = if toc_title == none {
      auto
    } else {
      toc_title
    }
    block(above: 0em, below: 2em)[
    #outline(
      title: toc_title,
      depth: toc_depth,
      indent: toc_indent
    );
    ]
  }

  doc
}

#set table(
  inset: 6pt,
  stroke: none
)
#let brand-color = (:)
#let brand-color-background = (:)
#let brand-logo = (:)

#set page(
  paper: "us-letter",
  margin: (bottom: 1in,left: 1in,right: 1in,top: 1in,),
  numbering: "1",
  columns: 1,
)

#show: doc => article(
  lang: "en",
  font: ("EB Garamond",),
  fontsize: 11pt,
  linkcolor: [012169],
  toc_title: [Table of contents],
  toc_depth: 3,
  doc,
)

// Haoran (Matt) Wan, Academic CV
// Last revised Winter 2026.
// Render with: quarto render Haoran-Wan-CV.qmd
// Design: black text throughout; Duke Navy (#012169) is the only color,
// used for the name, section headings, section rules, and links.

#let navy = rgb("#012169")

#set document(
  title: "Haoran (Matt) Wan, Curriculum Vitae",
  author: "Haoran (Matt) Wan",
  keywords: ("behavioral science", "decision making", "discounting", "aging")
)
#set page(
  paper: "us-letter",
  margin: (left: 1in, right: 1in, top: 1in, bottom: 1in),
  // Running header on continuation pages only; page 1 carries the title block.
  header: context {
    if counter(page).get().first() > 1 {
      set text(size: 9.5pt)
      grid(
        columns: (1fr, 1fr),
        align: (left, right),
        [Haoran (Matt) Wan],
        [Curriculum Vitae, Winter 2026]
      )
    }
  },
  footer: context {
    align(center, text(size: 9.5pt)[#counter(page).get().first()])
  }
)
#set text(font: "EB Garamond", size: 11pt, fill: black)
// Body text, lists, and dated entries use the same spacing throughout.
#let paragraph-gap = 0.92em
#let body-leading = 0.7em
#set par(justify: false, leading: body-leading, spacing: paragraph-gap)
#set block(spacing: paragraph-gap)
#show link: set text(fill: navy)

// Use native headings for tagged PDF structure and the bookmark tree.
// The surrounding blocks keep the same spacing and section rules.
#set heading(numbering: none, outlined: true, bookmarked: true)
#show heading: set block(above: 0pt, below: 0pt)
#show heading: set text(size: 11pt, weight: "bold", fill: black)
#show heading.where(level: 1): set text(size: 13pt, fill: navy)

#let section(title) = {
  block(above: paragraph-gap + 6pt, breakable: false, sticky: true, width: 100%)[
    #heading(level: 1)[#title]
    #v(-6pt)
    #line(length: 100%, stroke: 0.5pt + navy)
    #v(-3pt)
  ]
}

#let subsection(title) = {
  block(breakable: false, sticky: true)[#heading(level: 2)[#title]]
}

// Dated entries and references share the same hanging indent.
#let entry(date, body, date-width: 0.95in) = {
  block(breakable: false, width: 100%)[
    #grid(
      columns: (1fr, date-width),
      column-gutter: 0.15in,
      par(hanging-indent: 0.3in)[#body],
      align(right)[#date]
    )
  ]
}

#let credential(date, body) = entry(date, [#h(0.3in)#body], date-width: auto)

#let item(body) = {
  block(breakable: false, width: 100%)[
    #par(hanging-indent: 0.3in)[#body]
  ]
}

#let institution(name, location) = subsection([#name#text(weight: "regular")[, #location]])
#let doi(id) = box(link("https://doi.org/" + id))

// Title block
#align(center)[
  #text(size: 28pt, weight: "bold", fill: navy)[Haoran (Matt) Wan]
  #v(-10pt)
  #text(size: 10pt, tracking: 1.6pt)[CURRICULUM VITAE]
]
#v(-4pt)
#line(length: 100%, stroke: 0.5pt + navy)
#v(-3pt)

#grid(
  columns: (1fr, 1fr),
  column-gutter: 0in,
  [
    Assistant Professor of Behavioral Science \
    Duke Kunshan University \
    Division of Social Sciences \
    Kunshan,~Jiangsu,~China
  ],
  align(right)[
    #link("mailto:haoran.wan@dukekunshan.edu.cn")[#text("haoran.wan@dukekunshan.edu.cn")] \
    #link("https://haoranwan.com")[haoranwan.com] \
    ORCID #link("https://orcid.org/0000-0002-3434-3146")[0000-0002-3434-3146] \
    #link("https://scholar.google.com/citations?user=wOmVqukAAAAJ&hl=en")[Google Scholar] ·
    #link("https://github.com/haoranmattwan")[GitHub] ·
    #link("https://osf.io/ptvar/")[OSF]
  ]
)

#section([Academic Appointments])

#entry([2026–Present], [
  *Duke Kunshan University*, Kunshan,~Jiangsu,~China \
  Assistant Professor of Behavioral Science, Division of Social Sciences \
  Director, Behavioral Economics Laboratory
])

#section([Education])

#institution([Washington University in St. Louis], [St.~Louis,~MO,~USA])

#credential([May 2026], [*Ph.D.*, Psychological & Brain Sciences \
  Dissertation: _Age, income, and the discounting of delayed and probabilistic rewards: The roles of financial resources and attribute salience_ \
  Co-advisors: Leonard Green and Joel Myerson
])

#credential([May 2026], [*Graduate Certificate* in Quantitative Data Analysis])

#credential([December 2023], [*M.A.*, Psychological & Brain Sciences \
  Thesis: _Discounting of delayed and probabilistic outcomes across the adult lifespan_
])

#institution([Reed College], [Portland,~OR,~USA])

#credential([May 2021], [*B.A.*, Economics and Psychology \
  Senior thesis: _Bayesian econometric analysis of individual spending, labor supply, and deferred consumption in a laboratory-based token economy_ \
  Co-advisors: Timothy Hackenberg and Denise Hare
])

#section([Research Funding and Fellowships])

#entry([2026], [*Faculty Start-up Fund*, Duke Kunshan University, Kunshan,~Jiangsu,~China.])
#entry([2025], [*Pivot 314 Fellowship* (career development), Washington University in St. Louis, St.~Louis,~MO,~USA.], date-width: auto)
#entry([2021–2026], [*University Fellowship* (doctoral), Washington University in St. Louis, St.~Louis,~MO,~USA.])
#entry([2020], [*Student Summer Research Fellowship* (undergraduate), Reed College, Portland, OR, USA.], date-width: auto)
#entry([2018, 2019], [*Opportunity Grants* (undergraduate research), Reed College, Portland, OR, USA.])

#section([Awards and Honors])

#entry([2023, 2025], [*Sallie P. Asche Travel Award*, Center for Vital Longevity, Dallas, TX, USA.])
#entry([2022], [*Tony Nevin Student Award*, Society for the Quantitative Analyses of Behavior.])
#entry([2021], [*Gerald M. Meier Award for Distinction in Economics*, Reed College, Portland, OR, USA.], date-width: 0.45in)
#entry([2019–2021], [*Commendation for Excellence*, Reed College, Portland, OR, USA.])

#section([Peer-Reviewed Publications])

#block(sticky: true)[#text(size: 9.5pt, style: "italic")[Analysis code and available data are linked at #link("https://haoranwan.com/publications.html")[haoranwan.com/publications.html].]]

#item([*Wan, H.*, Myerson, J., Green, L., Strube, M. J., & Hale, S. (2026). Age, income, and the discounting of delayed and probabilistic rewards. _Frontiers in Psychology, 17_, 1765142. #doi("10.3389/fpsyg.2026.1765142")])

#item([*Wan, H.*, Tan, L., & Hackenberg, T. D. (2026). Behavioral economic analysis of pigeons’ token accumulation and reinforcer demand in a laboratory-based token economy. _Journal of the Experimental Analysis of Behavior, 125_(2), e70095. #doi("10.1002/jeab.70095")])

#item([Myerson, J., Green, L., Vanderveldt, A., & *Wan, H.* (2026). Delay–probability asymmetry in discounting: An anomaly in multiattribute choice. _Journal of the Experimental Analysis of Behavior, 126_(1), e70123. #doi("10.1002/jeab.70123")])

#item([*Wan, H.*, Green, L., & Myerson, J. (2025). Brief assessments of delay discounting: Two-amount monetary choice and delayed losses questionnaires. _The Psychological Record, 75_(4), 591–597. #doi("10.1007/s40732-025-00665-w")])

#item([*Wan, H.*, Myerson, J., Green, L., Strube, M. J., & Hale, S. (2025). Age, income, and the discounting of delayed monetary losses. _The Journals of Gerontology: Series B, 80_(11), gbaf162. #doi("10.1093/geronb/gbaf162")])

#item([Oliveira, L., Green, L., Myerson, J., & *Wan, H.* (2025). Discounting of probabilistic food reinforcement by pigeons. _Journal of the Experimental Analysis of Behavior, 124_(1), e70042. #doi("10.1002/jeab.70042")])

#item([*Wan, H.*, Green, L., & Myerson, J. (2024). Delayed monetary losses: Do different procedures and discounting measures assess the same construct? _Behavioural Processes, 222_, 105101. #doi("10.1016/j.beproc.2024.105101")])

#item([*Wan, H.*, Myerson, J., Green, L., Strube, M. J., & Hale, S. (2024). Age-related differences in delay discounting: Income matters. _Psychology and Aging, 39_(6), 632–643. #doi("10.1037/pag0000818")])

#item([*Wan, H.*, Myerson, J., & Green, L. (2023). Individual differences in degree of discounting: Do different procedures and measures assess the same construct? _Behavioural Processes, 208_, 104864. #doi("10.1016/j.beproc.2023.104864")])

#item([Schulingkamp, R., *Wan, H.*, & Hackenberg, T. D. (2023). Social familiarity and reinforcement value: A behavioral-economic analysis of demand for social interaction with cagemate and non-cagemate female rats. _Frontiers in Psychology, 14_, 1158365. #doi("10.3389/fpsyg.2023.1158365")])

#item([Kirkman, C., *Wan, H.*, & Hackenberg, T. D. (2022). A behavioral-economic analysis of demand and preference for social and food reinforcement in rats. _Learning and Motivation, 77_, 101780. #doi("10.1016/j.lmot.2021.101780")])

#item([*Wan, H.*, Kirkman, C., Jensen, G., & Hackenberg, T. D. (2021). Failure to find altruistic food sharing in rats. _Frontiers in Psychology, 12_, 696025. #doi("10.3389/fpsyg.2021.696025")])

#section([Work in Preparation])

#item([*Wan, H.* Age, income, and the discounting of rewards that are both delayed and probabilistic: The effects of financial and cognitive resources. _Manuscript in preparation._])

#item([*Wan, H.*, Myerson, J., & Green, L. Asymmetric conditioning in the discounting of delayed, probabilistic rewards: A test of three combination rules. _Manuscript in preparation._])

#item([*Wan, H.*, Myerson, J., & Green, L. Delay and probability discounting: From standard to more complex, multi-attribute choice options. _Book chapter in preparation._])

#section([Presentations])

#subsection([Research Seminars])

#item([*Wan, H.* (2026, October 29). _Age differences in intertemporal and risky choice: Financial resources and task structure._ Brown Bag Seminar, Division of Social Sciences, Duke Kunshan University, Kunshan,~Jiangsu,~China.])

#item([*Wan, H.* (2023, April). _The effects of age and income on the discounting of delayed rewards._ Brown Bag Seminar, Department of Psychological & Brain Sciences, Washington University in St. Louis, St.~Louis,~MO,~USA.])

#item([*Wan, H.* (2021, December). _Comparison of the monetary choice questionnaire and the adjusting-amount procedure for measuring delay discounting._ Brown Bag Seminar, Department of Psychological & Brain Sciences, Washington University in St. Louis, St.~Louis,~MO,~USA.])

#subsection([Panel Discussions])

#item([*Wan, H.* (2026, November 14). _AI for research and education_ \[Invited panelist\]. Amplified Individual: Seeing the Individual in AI, Duke Kunshan University, Kunshan,~Jiangsu,~China.])

#item([*Wan, H.* (2026, September). _Is AI making us stupid?_ \[Panel discussion\]. University Dialogue Series, Duke Kunshan University, Kunshan,~Jiangsu,~China.])

#subsection([Conference Talks])

#item([*Wan, H.*, Myerson, J., & Green, L. (2022, May). _Comparison of the adjusting-amount procedure and the monetary choice questionnaire for measuring delay discounting._ 44th Annual Meeting of the Society for the Quantitative Analyses of Behavior, Boston, MA, USA.])

#item([Hackenberg, T. D., Kirkman, C. F., *Wan, H.*, & Franceschini, C. (2019, September). _Behavioral economics of food and social reinforcement._ 10th International Meeting of the Association for Behavior Analysis International, Stockholm, Sweden.])

#subsection([Conference Posters])

#item([*Wan, H.*, Green, L., & Myerson, J. (2025, May). _Brief assessments of delay discounting: Two-amount monetary choice and delayed losses questionnaires._ 51st Annual Convention of the Association for Behavior Analysis International, Washington, DC, USA.])

#item([*Wan, H.*, Green, L., Myerson, J., Strube, M., Hale, S., & Chen, D. (2025, February). _Age, income, and the discounting of delayed monetary losses._ 8th Dallas Aging and Cognition Conference, Dallas, TX, USA.])

#item([*Wan, H.*, Green, L., & Myerson, J. (2024, May). _Discounting delayed losses: Do different procedures and measures assess the same construct?_ 50th Annual Convention of the Association for Behavior Analysis International, Philadelphia, PA, USA.])

#item([*Wan, H.*, Myerson, J., Green, L., & Strube, M. (2024, May). _Discounting of rewards that are both delayed and probabilistic: A comparison of models._ 46th Annual Meeting of the Society for the Quantitative Analyses of Behavior, Philadelphia, PA, USA.])

#item([*Wan, H.*, Green, L., & Myerson, J. (2023, May). _Changes in discounting of gains and losses across adulthood._ 49th Annual Convention of the Association for Behavior Analysis International, Denver, CO, USA.])

#item([*Wan, H.*, Schulingkamp, R., & Hackenberg, T. (2023, May). _Social familiarity and reinforcement value: A behavioral-economic analysis of demand for social interaction in rats._ 45th Annual Meeting of the Society for the Quantitative Analyses of Behavior, Denver, CO, USA.])

#item([*Wan, H.*, Green, L., Myerson, J., Strube, M., & Hale, S. (2023, February). _The effects of age and income on discounting of delayed rewards._ 7th Dallas Aging and Cognition Conference, Dallas, TX, USA.])

#item([Cao, A., Tan, L., *Wan, H.*, & Hackenberg, T. D. (2022, May). _Own- and cross-price demand elasticity with specific and generalized conditioned reinforcers in a token economy with pigeons._ 44th Annual Meeting of the Society for the Quantitative Analyses of Behavior, Boston, MA, USA.])

#item([*Wan, H.*, Tan, L., & Hackenberg, T. D. (2021, May). _Economic analysis of pigeons’ token production, exchange, and accumulation in a laboratory-based token economy._ 43rd Annual Meeting of the Society for the Quantitative Analyses of Behavior (virtual).])

#item([*Wan, H.*, Kirkman, C. F., Franceschini, C., & Hackenberg, T. D. (2019, May). _Failure to find altruistic behavior in rats._ 45th Annual Convention of the Association for Behavior Analysis International, Chicago,~IL,~USA.])

#section([Teaching])

#[
  // Keep the roles flush left and indent every course by the usual 0.3 in.
  #set block(spacing: body-leading)
  #let course(date, body) = entry(date, [#h(0.3in)#body], date-width: auto)

  #institution([Duke Kunshan University], [Kunshan,~Jiangsu,~China])

  #course([Fall~2026, Spring~2027 _(scheduled)_], [BEHAVSCI 101: _Introduction to Behavioral Science_])
  #course([Fall~2026, Spring~2027 _(scheduled)_], [BEHAVSCI 202: _Institutions, Groups, and Society_])

  #institution([Washington University in St. Louis], [St.~Louis,~MO,~USA])

  #block(sticky: true)[Graduate Teaching Assistant]
  #course([Spring 2025], [PSYCH 5068: _Hierarchical Linear Models_ (M. J. Strube)])

  #block(sticky: true)[Lecturer]
  #course([Fall 2024], [PSYCH 102: _First-Year Opportunity: Contemporary Issues in Psychology_])

  #block(sticky: true)[Assistant to Instructor]
  #course([Spring 2024], [PSYCH 3890: _Advanced Psychological Statistics_ (S. Cooper & J. Jackson)])
  #course([Fall 2022, Fall 2023], [PSYCH 361: _Psychology of Learning_ (L. Green)])
  #course([Spring 2023], [PSYCH 5068: _Hierarchical Linear Models_ (M. J. Strube)])

  #institution([Reed College], [Portland, OR, USA])

  #entry([2020–2021], [
    Teaching Assistant \
    ECON 201: _Introduction to Economic Analysis_ (D. Hare) \
    PSYCH 203: _Learning & Comparative Psychology_ (T. Hackenberg) \
    PSYCH 373: _Learning_ (T. Hackenberg)
  ])
]

#section([Research Supervision and Mentoring])

#institution([Duke Kunshan University], [Kunshan,~Jiangsu,~China])

#block(sticky: true)[Faculty Advisor]

#entry([2026–Present], [*A. Salazar* (Class of 2028). _The effects of preferred athletic clothing on exercise performance and self-perception._ Undergraduate capstone project.])
#entry([2026–Present], [#link("https://ine.dukekunshan.edu.cn/project/b-e-s-t/")[*B.E.S.T.*] _Pre-psychological counselling: Improving the first step of psychological help-seeking in China._ DKU Innovation Incubator research project.])

#institution([Washington University in St. Louis], [St.~Louis,~MO,~USA])

#entry([2025], [*W. Mars*. _Discounting of probabilistic losses across the adult lifespan._ Research project.])
#entry([2025], [*D. Chen*. _Age, income, and the discounting of delayed monetary losses._ Research project.])

#entry([2024], [*S. Salazar*. _From simple to complex: The predictive validity of reward discounting in financial and health domains._ Research project.])
#entry([2023], [*D. Rosenthal*. _Do you (scarcity) mind(set)? A subjective examination of scarcity theory._ Senior honors thesis.])
#entry([2022], [*M. Sheldon*. _The relation between probability and delay discounting: What is the immediate probabilistic value of a delayed reward?_ Honors thesis.])

#section([Academic and Professional Service])

Ad hoc reviewer for the _Journal of the Experimental Analysis of Behavior_ and _Behavioural Processes_.

#entry([2024], [Judge, 29th Graduate Student Research Symposium, Washington~University~in~St.~Louis, St.~Louis,~MO,~USA.])
#entry([2023], [Volunteer, Society for the Quantitative Analyses of Behavior.])
#entry([2022–2023], [Chair, Graduate Student Brown Bag Series, Department of Psychological & Brain Sciences, Washington University in St. Louis, St.~Louis,~MO,~USA.])

#section([Industry Experience])

#entry([Fall~2025], [Software Engineer, Swipesum, St.~Louis,~MO,~USA.], date-width: auto)
#entry([Summer~2025], [Data Scientist, Swipesum, St.~Louis,~MO,~USA.], date-width: auto)
#entry([Summer~2024], [Quantitative Medicine Analyst, Critical Path Institute, Tucson,~AZ,~USA.], date-width: auto)
#entry([Summer~2019], [Legal & Fixed-Income Analyst, Shenzhen Stock Exchange, Shenzhen,~Guangdong,~China.], date-width: auto)

#section([Professional Development])

#entry([2026], [Certificate in Innovative Curriculum Design and Pedagogy, Duke Kunshan University, Kunshan,~Jiangsu,~China.])
#entry([2026], [Learning Innovation Fellowship (LIF) Program, Center for Teaching and Learning, Duke~Kunshan~University, Kunshan,~Jiangsu,~China. Certificate awarded August~2026.])

#section([Methodological and Computational Skills])

#item([*Quantitative methods.* Experimental design, psychometrics, Bayesian and hierarchical modeling, mixed-effects models, and mathematical modeling of choice.])
#item([*Statistical computing.* R and Stan.])
#item([*Open and reproducible research.* Git, GitHub, OSF, Quarto, and R Markdown.])

#section([Professional Affiliations])

Association for Psychological Science \
Association for Behavior Analysis International \
Society for the Quantitative Analyses of Behavior \
American Psychological Association, Division 25 (Behavior Analysis)



