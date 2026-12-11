#import "/kanji/lib/theme.typ": INK, INK-SOFT, RULE, GUIDE, ACCENT, JP-SERIF, JP-SANS, P, rule
#import "data.typ": *
#import "blocs.typ": *

// --- repérage -----------------------------------------------------------------
// Chaque fiche dépose `#metadata(id)<point>` : `query` rend sa page RÉELLE après
// mise en page. Index et auto-tests renvoient à ces pages — une table de
// repérage fausse se lit comme une juste, d'où l'assertion.
//
// ⚠ L'étiquette se COLLE à l'élément (`[#metadata(x)<point>]`) : séparée d'un
// espace, elle ne s'attache à rien et `query` rend une liste vide, sans erreur
// (panne déjà payée dans le cahier de kanji). À appeler sous `context`.
#let pages-des-points() = {
  let m = (:)
  for it in query(<point>) { m.insert(it.value, it.location().page()) }
  assert(
    m.len() == GRAM.len(),
    message: "index : " + str(m.len()) + " points repérés sur " + str(GRAM.len()),
  )
  m
}

#let titre-section(titre) = {
  heading(level: 1, titre)
  v(-1mm)
  rule(thickness: 0.7pt, paint: INK)
  v(2mm)
}

// --- liminaire ------------------------------------------------------------------
#let page-titre = {
  set align(center + horizon)
  box(height: 30mm, align(center + horizon, text(size: 24mm)[文法]))
  v(5mm)
  text(size: P(10), font: JP-SANS, weight: "bold")[Leçons de grammaire]
  linebreak()
  text(size: P(8), font: JP-SANS)[JLPT N3]
  v(4mm)
  text(size: P(5.8), fill: INK-SOFT)[
    #CHAPTERS.len() leçons · #POINTS points · #EXAMPLES.len() phrases d'exemple \
    et #ANNEXE.len() points de référence en annexe
  ]
  v(6mm)
  text(size: P(5), fill: INK-SOFT)[Composé depuis le graphe du projet \ reMarkable Paper Pro Move — 92 × 163 mm]
}

#let mode-emploi = {
  titre-section[Comment se servir de ce livre]
  set par(justify: true)
  let b(x) = block(spacing: 3mm, x)
  b[*Une fiche par point de grammaire*, dans l'ordre des leçons de l'app : le
    livre en est le compagnon, page à page. En tête la forme, son niveau JLPT
    et ses variantes ; puis le sens, et la *construction* — ce à quoi la forme
    s'accroche (V(て形), N(の), etc.).]
  b[*Les exemples* portent leurs lectures au-dessus des kanji, en petit. Un
    kanji sans lecture est un mot que le dictionnaire du projet ne connaît
    pas : mieux vaut un kanji nu qu'une lecture fausse.]
  b[*Sous chaque exemple, l'analyse* reprend la phrase morceau par morceau,
    en pastilles colorées selon le rôle du morceau — les mêmes que dans le
    cours de l'app. Le sens de chaque morceau est écrit dessous.]
  block(spacing: 3mm, legende-roles)
  b[*Les lignes sous chaque fiche sont pour vous.* Écrivez-y au stylet une
    phrase à vous avec la forme du jour — c'est elle qui fixe un point, pas la
    relecture de celle du livre. Une phrase sur votre propre journée vaut
    mieux qu'une phrase correcte et impersonnelle.]
  b[*Chaque leçon s'ouvre sur un panorama* de ses points, avec leur sens : en
    révision, cachez la colonne de droite et nommez le sens de chaque forme.]
  b[*Chaque leçon se ferme sur un auto-test* : une phrase française par point,
    à traduire en japonais avec la forme indiquée. Le corrigé est la page de
    la fiche, donnée à côté — on y retrouve la phrase du livre, mais toute
    traduction correcte est juste.]
  b[*Puis sur son vocabulaire* : tous les mots de ses exemples, avec lecture
    et sens, rangés dans l'ordre des kana.]
  b[*L'annexe* regroupe les #ANNEXE.len() points du référentiel qu'aucune leçon
    n'enseigne encore, par niveau, sans exemple. *L'index des formes* renvoie
    à toutes les pages, leçons et annexe.]
}

#let sommaire = {
  titre-section[Sommaire]
  show outline.entry.where(level: 1): set text(size: P(6), weight: "regular")
  outline(title: none, depth: 1, indent: 0mm)
}

// --- ouverture de leçon ------------------------------------------------------------
#let ouverture(c) = {
  heading(level: 1)[Leçon #c.numero — #c.titre]
  v(-1mm)
  rule(thickness: 0.7pt, paint: INK)
  v(1.5mm)
  text(size: P(5.2), fill: INK-SOFT)[#c.points.len() points#if c.lexique.len() > 0 [ · #c.lexique.len() mots de vocabulaire en fin de leçon]. En révision : cachez la colonne de droite et retrouvez le sens de chaque forme.]
  v(2.5mm)
  for g in c.points {
    block(spacing: 2mm, breakable: false, grid(
      columns: (30mm, 1fr),
      column-gutter: 2.5mm,
      text(size: P(6.4), font: JP-SANS, weight: "bold")[#form(g)],
      text(size: P(5.3), fill: INK-SOFT)[#gloss(g)],
    ))
    line(length: 100%, stroke: 0.3pt + GUIDE)
  }
}

// --- la fiche ------------------------------------------------------------------------
#let encadre(etiquette, corps) = block(
  width: 100%,
  inset: (left: 2.5mm, y: 1.2mm),
  stroke: (left: 1.2pt + ACCENT),
  spacing: 3mm,
  {
    text(size: P(4.6), fill: ACCENT, font: JP-SANS, weight: "bold")[#etiquette]
    linebreak()
    corps
  },
)

#let exemple(e, i) = block(spacing: 4mm, {
  // Numéro aligné sur la PREMIÈRE ligne de base : une phrase qui passe à la
  // ligne le laissait sinon en face de la seconde. Le décalage est la rangée
  // des lectures, que chaque boîte de `phrase` réserve même vide.
  grid(
    columns: (5mm, 1fr),
    align: (left + top, left + top),
    pad(top: P(4.4) * 1.25 + 0.4mm, text(size: P(6.5), fill: ACCENT, font: JP-SANS, weight: "bold")[#(i + 1).]),
    phrase(f(e, "jlpt:jp"), lectures: lectures-de(e)),
  )
  pad(left: 5mm, {
    v(0.5mm)
    text(size: P(5), fill: INK-SOFT, style: "italic")[#f(e, "jlpt:romaji")]
    v(0.6mm)
    block(spacing: 1.2mm, text(size: P(6.2))[#gloss(e)])
    v(1.2mm)
    analyse(tokens-de(e), lectures: lectures-de(e))
  })
})

#let fiche(g, lecon: none) = {
  [#metadata(f(g, "@id"))<point>]
  // Le heading de niveau 2 donne le SIGNET du PDF : sur la liseuse, la table
  // des matières mène directement à une forme.
  heading(level: 2, outlined: false, bookmarked: true, text(size: P(11))[#form(g)])
  v(-0.5mm)
  {
    set text(size: P(4.8))
    if level(g) != none { badge(level(g), encre: white, fond: if level(g) == "N3" { ACCENT } else { INK-SOFT }) }
    if lecon != none { h(1.5mm); text(fill: INK-SOFT, font: JP-SANS)[Leçon #lecon] }
  }
  let alt = alt-forms(g)
  if alt.len() > 0 {
    v(0.5mm)
    text(size: P(5.4), fill: INK-SOFT)[Variante#if alt.len() > 1 [s] : #alt.join("、")]
  }
  v(1.5mm)
  rule()
  v(1.5mm)
  block(spacing: 3mm, text(size: P(7.2), weight: "bold")[#gloss(g)])
  if structure(g) != none { encadre("CONSTRUCTION", text(size: P(6.6))[#structure(g)]) }
  for (i, e) in examples-for(g).enumerate() { exemple(e, i) }
  lignes(consigne: [À vous : une phrase avec #form(g)])

}

// --- auto-test -------------------------------------------------------------------------
// Une phrase française par point (la première de ses exemples), à remettre en
// japonais. Le renvoi est la page de la fiche : le corrigé est le livre lui-même.
#let auto-test(c) = {
  heading(level: 2, outlined: false, bookmarked: true)[Auto-test — leçon #c.numero]
  v(-1mm)
  rule(thickness: 0.7pt, paint: INK)
  v(1mm)
  text(size: P(5.2), fill: INK-SOFT)[Traduisez en japonais avec la forme indiquée. Corrigé : la page de la fiche.]
  v(1mm)
  context {
  let pages = pages-des-points()
  let n = 0
  for g in c.points {
    let es = examples-for(g)
    if es.len() == 0 { continue }
    n += 1
    block(spacing: 0mm, breakable: false, {
      v(3mm)
      grid(
        columns: (5mm, 1fr, auto),
        column-gutter: 1mm,
        text(size: P(5.6), fill: ACCENT, font: JP-SANS, weight: "bold")[#n.],
        text(size: P(6))[#gloss(es.first())],
        text(size: P(4.8), fill: INK-SOFT, font: JP-SANS)[#form(g) · p. #pages.at(f(g, "@id"))],
      )
      v(LIGNE)
      line(length: 100%, stroke: 0.4pt + GUIDE)
    })
  }
  }
}

// --- vocabulaire de la leçon -------------------------------------------------------
// Tous les mots que les exemples de la leçon écrivent avec leur lecture, une
// seule fois chacun, en ordre gojūon (cf. `grammaire/analyses.ts`). Il ferme la
// leçon : c'est là qu'on le relit avant de passer à la suivante.
#let vocabulaire(c) = if c.lexique.len() > 0 {
  heading(level: 2, outlined: false, bookmarked: true)[Vocabulaire — leçon #c.numero]
  v(-1mm)
  rule(thickness: 0.7pt, paint: INK)
  v(1mm)
  text(size: P(5.2), fill: INK-SOFT)[Les #c.lexique.len() mots des exemples de la leçon. En révision : cachez la colonne de droite.]
  v(2mm)
  // Une ligne par mot : mot et lecture à gauche, sens à droite. Sur deux lignes,
  // la leçon 4 (71 mots) prenait sept pages pour une liste qu'on parcourt.
  for e in c.lexique {
    block(spacing: 0mm, breakable: false, {
      grid(
        columns: (36mm, 1fr),
        column-gutter: 2mm,
        align: (left + bottom, left + bottom),
        [#text(size: P(6.6))[#e.mot] #h(0.8mm) #text(size: P(4.4), fill: INK-SOFT)[#e.lecture]],
        text(size: P(5.4))[#if e.sens == none { text(fill: INK-SOFT)[—] } else { e.sens }],
      )
      v(0.9mm)
      line(length: 100%, stroke: 0.3pt + GUIDE)
      v(0.9mm)
    })
  }
}

// --- annexe ------------------------------------------------------------------------------
#let entree-annexe(g) = block(spacing: 2.6mm, breakable: false, {
  [#metadata(f(g, "@id"))<point>]
  text(size: P(6.6), font: JP-SANS, weight: "bold")[#form(g)]
  let alt = alt-forms(g)
  if alt.len() > 0 { text(size: P(5), fill: INK-SOFT)[ (#alt.join("、"))] }
  linebreak()
  if gloss(g) != none { text(size: P(5.6))[#gloss(g)] }
  if structure(g) != none {
    linebreak()
    text(size: P(5.2), fill: ACCENT)[#structure(g)]
  }
})

#let annexe = {
  titre-section[Annexe — points hors leçons]
  text(size: P(5.4), fill: INK-SOFT)[
    Points du référentiel qu'aucune leçon n'enseigne encore : ni exemple ni place
    dans la progression. Classés par niveau, puis par forme.
  ]
  for n in NIVEAUX {
    let gs = annexe-par-niveau(n)
    if gs.len() == 0 { continue }
    v(2mm)
    heading(level: 2, outlined: false, bookmarked: true)[#if n == none [Sans niveau] else [#n] (#gs.len())]
    v(1mm)
    for g in gs { entree-annexe(g) }
  }
}

// --- index ---------------------------------------------------------------------------------
#let index-formes = {
  titre-section[Index des formes]
  context {
    let pages = pages-des-points()
    let lignes = GRAM.map(g => (cle: cle-index(form(g)), forme: form(g), page: pages.at(f(g, "@id"))))
    set text(size: P(5.4))
    columns(2, gutter: 3mm, for e in lignes.sorted(key: e => (e.cle, e.page)) {
      block(spacing: 1.3mm, width: 100%, {
        text(font: JP-SANS)[#e.forme]
        box(width: 1fr, repeat(text(fill: luma(190))[.]))
        text(fill: INK-SOFT)[#e.page]
      })
    })
  }
}
