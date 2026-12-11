#import "/kanji/lib/theme.typ": INK, INK-SOFT, RULE, GUIDE, ACCENT, P, rule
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

// En-tête de section : surtitre, titre, filet. `niveau: 2` pour les pages
// internes d'une leçon (auto-test, vocabulaire) : signet sous la leçon, et le
// pied de page garde le nom de la leçon.
// ⚠ Le corps du heading reste du TEXTE NU, le style vient d'un `set` autour :
// pied de page et sommaire relisent `heading.body`, et un `text(size: …)` posé
// dedans les faisait imprimer en corps de titre (« MODE D'EMPLOI » en 15 pt).
#let titre-section(titre, sur: none, niveau: 1, chapeau: none, sommaire: true) = {
  if sur != none { block(spacing: 1.2mm, surtitre(sur)) }
  {
    set text(size: P(10), font: JP-SANS, weight: "bold")
    heading(level: niveau, outlined: niveau == 1 and sommaire, bookmarked: true, titre)
  }
  // La boîte d'un titre s'arrête à la ligne de BASE : les descendantes (et le
  // bas des kanji) passent dessous. L'écart se compte donc depuis la base.
  v(2.8mm)
  filet
  v(2.6mm)
  if chapeau != none {
    block(spacing: 3mm, text(size: P(5.2), fill: INK-SOFT, style: "italic", chapeau))
  }
}

// --- liminaire ------------------------------------------------------------------
// Page de titre : une bande d'accent sur le bord, le reste aligné à gauche.
// Le centrage symétrique est ce qu'on fait par défaut ; un fer à gauche avec
// une grande respiration en haut est ce qu'on fait exprès.
#let page-titre = {
  place(top + left, dx: -5mm, dy: -6mm, rect(width: 3.2mm, height: 163mm, fill: ACCENT))
  v(22mm)
  surtitre("JLPT N3 · Grammaire")
  v(3mm)
  box(height: 28mm, align(left + horizon, text(size: 25mm, font: JP-SERIF)[文法]))
  v(5mm)
  text(size: P(11.5), font: JP-SANS, weight: "bold")[Leçons de grammaire]
  v(3mm)
  filet
  v(4mm)
  set text(size: P(5.6), fill: INK-SOFT)
  set par(leading: 0.7em)
  (
    [#CHAPTERS.len() leçons],
    [#POINTS points de grammaire],
    [#EXAMPLES.len() phrases analysées],
    [#CHAPTERS.map(c => c.lexique.len()).sum() mots de vocabulaire],
  ).join(linebreak())
  v(1fr)
  text(size: P(4.4))[Composé depuis le graphe du projet · reMarkable Paper Pro Move, 92 × 163 mm]
}

#let mode-emploi = {
  titre-section(sur: "Avant de commencer")[Mode d'emploi]
  set par(justify: true, leading: 0.5em)
  set text(size: P(5.9))
  let b(x) = block(spacing: 2.4mm, x)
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
  block(spacing: 2.4mm, legende-roles)
  b[*En bas de chaque fiche*, les mots de ses exemples, avec lecture et sens :
    de quoi lire la page sans la quitter.]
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

// Sommaire composé à la main depuis les titres de niveau 1 : `outline` rend des
// lignes uniformes, on veut le numéro de leçon en accent, détaché du titre.
#let sommaire = {
  titre-section(sur: "Table", sommaire: false)[Sommaire]
  context {
    for h in query(heading.where(level: 1, outlined: true)) {
      let n = h.location().page()
      let m = h.at("label", default: none)
      block(spacing: 0mm, breakable: false, {
        v(1.15mm)
        grid(
          columns: (1fr, auto),
          column-gutter: 2mm,
          align: (left + bottom, right + bottom),
          text(size: P(5.8))[#h.body],
          text(size: P(5.4), fill: ACCENT, font: JP-SANS, weight: "bold")[#n],
        )
        v(1.15mm)
        line(length: 100%, stroke: 0.3pt + GUIDE)
      })
    }
  }
}

// --- ouverture de leçon ------------------------------------------------------------
// Ouverture : une vraie page de chapitre. Le titre de niveau 1 est CACHÉ
// (`hide`) : il porte le texte complet « Leçon 2 — … » pour le sommaire, les
// signets et le pied de page, pendant que la page montre le numéro en grand.
#let ouverture(c) = {
  place(hide(heading(level: 1)[Leçon #c.numero — #c.titre]))
  surtitre("Leçon")
  v(0.5mm)
  box(height: 15mm, align(left + horizon,
    text(size: 15mm, font: JP-SANS, weight: "bold", fill: ACCENT)[#if c.numero < 10 [0]#c.numero]))
  v(1.5mm)
  text(size: P(10), font: JP-SANS, weight: "bold")[#c.titre]
  v(3.5mm)
  filet
  v(2.5mm)
  text(size: P(5), fill: INK-SOFT, style: "italic")[#c.points.len() points#if c.lexique.len() > 0 [ · #c.lexique.len() mots de vocabulaire]. En révision, cachez la colonne de droite.]
  v(4mm)
  for g in c.points {
    block(spacing: 0mm, breakable: false, {
      v(1.1mm)
      grid(
        columns: (29mm, 1fr),
        column-gutter: 2.5mm,
        text(size: P(6.2), font: JP-SANS, weight: "bold")[#form(g)],
        text(size: P(5.1), fill: INK-SOFT)[#gloss(g)],
      )
      v(1.1mm)
      line(length: 100%, stroke: 0.3pt + GUIDE)
    })
  }
}

// --- la fiche ------------------------------------------------------------------------
#let encadre(etiquette, corps) = block(
  width: 100%,
  inset: (left: 2.8mm, right: 2mm, y: 1.8mm),
  fill: luma(244),
  stroke: (left: 1.4pt + ACCENT),
  spacing: 3.5mm,
  stack(dir: ttb, spacing: 1.4mm, surtitre(etiquette), corps),
)

#let exemple(e, i) = block(spacing: 4mm, {
  // Numéro aligné sur la PREMIÈRE ligne de base : une phrase qui passe à la
  // ligne le laissait sinon en face de la seconde. Le décalage est la rangée
  // des lectures, que chaque boîte de `phrase` réserve même vide.
  grid(
    columns: (5mm, 1fr),
    align: (left + top, left + top),
    pad(top: P(4.4) * 1.25 + 0.4mm, box(width: 3.8mm, height: 3.8mm, radius: 1.9mm, fill: ACCENT,
      align(center + horizon, text(size: P(4.6), fill: white, font: JP-SANS, weight: "bold")[#(i + 1)]))),
    phrase(f(e, "jlpt:jp"), lectures: lectures-de(e)),
  )
  pad(left: 5mm, {
    set text(size: P(6.2))
    // Pas de romaji : au N3 il court-circuite la lecture, les furigana suffisent.
    v(0.8mm)
    block(spacing: 1.2mm, text(size: P(6.2))[#gloss(e)])
    v(1.2mm)
    analyse(tokens-de(e), lectures: lectures-de(e))
  })
})

#let fiche(g, lecon: none) = {
  [#metadata(f(g, "@id"))<point>]
  grid(
    columns: (1fr, auto),
    align: (left + horizon, right + horizon),
    if lecon != none { surtitre("Leçon " + str(lecon.numero) + " · " + lecon.titre, encre: INK-SOFT) },
    if level(g) != none { badge(level(g), encre: white, fond: if level(g) == "N3" { ACCENT } else { INK-SOFT }) },
  )
  v(2mm)
  // Le heading de niveau 2 donne le SIGNET du PDF : sur la liseuse, la table
  // des matières mène directement à une forme.
  {
    set text(size: P(13), font: JP-SANS, weight: "bold")
    heading(level: 2, outlined: false, bookmarked: true, form(g))
  }
  v(1.2mm)
  let alt = alt-forms(g)
  if alt.len() > 0 {
    v(0.4mm)
    text(size: P(5.2), fill: INK-SOFT)[Variante#if alt.len() > 1 [s] : #alt.join("、")]
  }
  v(2.4mm)
  filet
  v(2.6mm)
  block(spacing: 3.5mm, text(size: P(7.4), weight: "bold")[#gloss(g)])
  if structure(g) != none { encadre("CONSTRUCTION", text(size: P(6.6))[#structure(g)]) }
  for (i, e) in examples-for(g).enumerate() { exemple(e, i) }
  definitions(mots-de(g))

}

// --- auto-test -------------------------------------------------------------------------
// Une phrase française par point (la première de ses exemples), à remettre en
// japonais. Le renvoi est la page de la fiche : le corrigé est le livre lui-même.
#let auto-test(c) = {
  titre-section(sur: "Leçon " + str(c.numero), niveau: 2,
    chapeau: [Traduisez en japonais avec la forme indiquée. Corrigé : la page de la fiche.])[Auto-test]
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
        text(size: P(5.4), fill: ACCENT, font: JP-SANS, weight: "bold")[#n],
        text(size: P(6))[#gloss(es.first())],
        text(size: P(4.6), fill: INK-SOFT, font: JP-SANS)[#form(g) #h(0.6mm) #text(fill: ACCENT, weight: "bold")[p. #pages.at(f(g, "@id"))]],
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
  titre-section(sur: "Leçon " + str(c.numero), niveau: 2,
    chapeau: [Les #c.lexique.len() mots des exemples de la leçon, dans l'ordre des kana. En révision, cachez la colonne de droite.])[Vocabulaire]
  // UNE grille, filets en bas de cellule : des blocs empilés héritaient chacun
  // de l'espacement entre blocs, et la liste s'étirait à 17 mots par page.
  grid(
    columns: (35mm, 1fr),
    column-gutter: 2mm,
    inset: (y: 1.25mm),
    align: (left + bottom, left + bottom),
    stroke: (bottom: 0.3pt + GUIDE),
    ..c.lexique.map(e => (
      [#text(size: P(6.4))[#e.mot] #h(0.6mm) #text(size: P(4.2), fill: INK-SOFT)[#e.lecture]],
      text(size: P(5.3))[#if e.sens == none { text(fill: INK-SOFT)[—] } else { e.sens }],
    )).flatten(),
  )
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
  titre-section(sur: "Annexe", chapeau: [Points du référentiel qu'aucune leçon n'enseigne encore : ni exemple ni place dans la progression. Classés par niveau, puis par forme.])[Points hors leçons]
  for n in NIVEAUX {
    let gs = annexe-par-niveau(n)
    if gs.len() == 0 { continue }
    v(3mm)
    heading(level: 2, outlined: false, bookmarked: true,
      surtitre[#if n == none [Sans niveau] else [Niveau #n] · #gs.len() points])
    v(1.5mm)
    for g in gs { entree-annexe(g) }
  }
}

// --- index ---------------------------------------------------------------------------------
#let index-formes = {
  titre-section(sur: "Repères")[Index des formes]
  context {
    let pages = pages-des-points()
    let lignes = GRAM.map(g => (cle: cle-index(form(g)), forme: form(g), page: pages.at(f(g, "@id"))))
    set text(size: P(5.4))
    columns(2, gutter: 3mm, for e in lignes.sorted(key: e => (e.cle, e.page)) {
      block(spacing: 1.3mm, width: 100%, {
        text(font: JP-SANS)[#e.forme]
        box(width: 1fr, repeat(text(fill: luma(190))[.]))
        text(fill: ACCENT, font: JP-SANS, weight: "bold")[#e.page]
      })
    })
  }
}
