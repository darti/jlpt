#import "/kanji/lib/theme.typ": INK, INK-SOFT, RULE, GUIDE, ACCENT, JP-SERIF, JP-SANS, P, rule
#import "data.typ": *

// ⚠ LA PAGE EST PORTRAIT ET LE CONTENU AUSSI — à l'inverse du cahier de kanji.
//
// Le cahier pivote ses pages parce qu'une grille d'écriture veut de la largeur.
// Ici on LIT : une colonne de 82 mm est la largeur d'une page de poche, et le
// texte coule d'une page à l'autre sans que le livre ait à se paginer lui-même
// (`paginer()` n'existe dans le cahier que parce qu'un bloc pivoté ne coule pas).
// Même dalle : 92 × 163 mm, le format exact du Paper Pro Move.
#let LARGEUR = 92mm
#let HAUTEUR = 163mm
#let MARGE-X = 5mm
#let MARGE-HAUT = 6mm
#let MARGE-BAS = 8mm

// Interligne des zones d'écriture : celui d'un cahier ligné. Plus serré, la
// pointe du stylet chevauche la ligne d'au-dessus ; plus large, une phrase de
// vingt caractères n'y tient plus.
#let LIGNE = 8mm

#let apply-theme(doc) = {
  set page(
    width: LARGEUR, height: HAUTEUR, fill: white,
    margin: (x: MARGE-X, top: MARGE-HAUT, bottom: MARGE-BAS),
    footer: context {
      let n = here().page()
      if n > 1 {
        set text(size: P(4.6), fill: INK-SOFT, font: JP-SANS)
        let ch = query(selector(heading.where(level: 1)).before(here()))
        grid(
          columns: (1fr, auto),
          if ch.len() > 0 { ch.last().body } else { [] },
          str(n),
        )
      }
    },
    footer-descent: 2.5mm,
  )
  set text(font: JP-SERIF, size: P(6.6), fill: INK, lang: "fr")
  set par(leading: 0.6em, justify: false)
  show heading: set text(font: JP-SANS)
  doc
}

#let badge(txt, encre: INK-SOFT, fond: luma(232)) = box(
  inset: (x: 1mm, y: 0.5mm),
  radius: 0.6mm,
  fill: fond,
  text(size: P(4.8), fill: encre, font: JP-SANS)[#txt],
)

// --- furigana en ligne --------------------------------------------------------
// Le cahier pose ses furigana en GRILLE, une colonne par segment : la phrase y
// tient toujours sur une ligne de 153 mm. Ici la colonne fait 82 mm et une
// phrase de 26 caractères passe à la ligne — une grille ne se coupe pas, elle
// déborde en silence. Chaque segment devient donc une BOÎTE de même gabarit
// (lecture au-dessus, base en dessous, lecture vide comprise) : toutes les
// boîtes s'alignent entre elles, et la ligne se coupe entre deux boîtes.
//
// Les morceaux non annotés sont redécoupés caractère par caractère : une boîte
// ne se coupe pas, et une suite de kana fusionnée serait insécable.
// Rend la LISTE des boîtes d'un texte annoté ; `phrase` et les pastilles
// d'analyse les assemblent chacune à sa façon.
#let boites-annotees(texte, lectures: (:), taille: P(8.4), taille-lecture: P(4.4), encre: INK, encre-lecture: INK-SOFT, police: JP-SERIF) = {
  let h-lecture = taille-lecture * 1.25
  let boite(base, lecture) = box(stack(
    dir: ttb,
    spacing: 0.4mm,
    box(height: h-lecture, align(center + bottom,
      if lecture == none { [] } else { text(size: taille-lecture, fill: encre-lecture)[#lecture] })),
    align(center, text(size: taille, fill: encre, font: police)[#base]),
  ))
  let morceaux = ()
  for s in segments-furigana(texte, lectures: lectures) {
    if s.lecture == none {
      for c in s.base.clusters() { morceaux.push(boite(c, none)) }
    } else {
      morceaux.push(boite(s.base, s.lecture))
    }
  }
  morceaux
}

#let phrase(texte, lectures: (:), taille: P(8.4), taille-lecture: P(4.4)) = {
  let morceaux = boites-annotees(texte, lectures: lectures, taille: taille, taille-lecture: taille-lecture)
  // L'espace de largeur nulle autorise la coupure entre deux boîtes.
  block(width: 100%, par(leading: 1mm, morceaux.join(sym.zws)))
}

// --- analyse en pastilles ---------------------------------------------------------
// Les MÊMES pastilles que le cours de l'app (`.vbreak`, src/styles/tailwind.css) :
// un jeton par morceau de la phrase, coloré par rôle, lectures au-dessus, sens
// en dessous. Le découpage vient de l'app elle-même (cf. `grammaire/analyses.ts`).
//
// Couleurs reprises de `.tok-*`. Sur l'encre couleur du Paper Pro Move les
// teintes sortent ternies : le texte reste donc blanc et GRAS sur un fond
// franc, jamais un gris sur un pastel.
#let ROLES = (
  noun: (couleur: rgb("#3f97a8"), nom: "nom / groupe"),
  part: (couleur: rgb("#b05a9a"), nom: "particule"),
  verb: (couleur: rgb("#5e81ac"), nom: "verbe / forme"),
  adj: (couleur: rgb("#cf8144"), nom: "adjectif い"),
  adjna: (couleur: rgb("#7d6bc0"), nom: "adjectif な"),
  adv: (couleur: rgb("#6a9e4f"), nom: "adverbe"),
)

// Largeur maximale du sens sous une pastille : au-delà, la glose passe à la
// ligne plutôt que d'élargir la pastille à toute la colonne.
#let GLOSE-MAX = 34mm

#let pastille(t, lectures: (:)) = {
  if t.role == "note" {
    return box(inset: (x: 1.6mm, y: 1.2mm), radius: 1.6mm, fill: luma(228),
      block(width: auto, text(size: P(4.6), fill: INK-SOFT, style: "italic")[#t.gloss]))
  }
  let couleur = ROLES.at(t.role, default: ROLES.noun).couleur
  let jp = boites-annotees(
    sans-lectures(t.jp),
    lectures: lectures + lectures-de-lignes((t.jp,)),
    taille: P(6.4), taille-lecture: P(3.6),
    encre: white, encre-lecture: white.transparentize(15%),
    // Gothique : un mincho blanc sur fond de couleur perd ses déliés.
    police: JP-SANS,
  ).join()
  box(inset: (x: 1.6mm, y: 1mm), radius: 1.6mm, fill: couleur, context {
    let w-jp = measure(jp).width
    let g = text(size: P(4.3), fill: white, weight: "bold")[#t.gloss]
    let w = calc.max(w-jp, calc.min(measure(g).width, GLOSE-MAX))
    stack(dir: ttb, spacing: 0.6mm,
      box(width: w, align(center, jp)),
      if t.gloss != "" { box(width: w, align(center, par(leading: 0.35em, g))) },
    )
  })
}

#let analyse(tokens, lectures: (:)) = if tokens.len() > 0 {
  block(width: 100%, spacing: 2mm, par(leading: 1.2mm,
    tokens.map(t => pastille(t, lectures: lectures)).join([#h(1mm)#sym.zws])))
}

#let legende-roles = {
  set text(size: P(4.6), fill: INK-SOFT)
  ROLES.values().map(r => box[#box(width: 2.4mm, height: 2.4mm, radius: 0.6mm, fill: r.couleur, baseline: 0.3mm) #r.nom]).join(h(3mm))
}

// --- zone d'écriture ----------------------------------------------------------
// Des lignes jusqu'en bas de la page : sur liseuse, le blanc qui reste sous une
// fiche est la place où l'on écrit SA phrase — c'est elle qui fixe un point, pas
// la relecture de celle du livre.
//
// ⚠ La place restante est DONNÉE par la mise en page (`block(height: 1fr)` puis
// `layout`), pas lue. Une première version lisait `here().position().y` : juste
// sur le papier, mais la hauteur de la zone dépend de la position, et une zone
// qui pousse la fiche suivante d'une page déplace toutes les positions d'après —
// Typst rendait « layout did not converge within 5 attempts », et les renvois
// de page des auto-tests n'étaient plus garantis.
//
// Moins de deux lignes : on n'en trace aucune plutôt qu'une zone où rien ne tient.
#let lignes(consigne: none) = block(width: 100%, height: 1fr, spacing: 0pt, layout(taille => {
  let tete = if consigne == none { 0mm } else { 6mm }
  let k = calc.floor((taille.height - tete) / LIGNE)
  if k >= 2 {
    if consigne != none {
      v(2mm)
      block(spacing: 0pt, text(size: P(5), fill: INK-SOFT, style: "italic")[#consigne])
    }
    // Lignes posées en `place` dans UN bloc de hauteur fixe : une suite de
    // `line` empilées hérite de l'espacement entre blocs (≈ 4 mm chacune).
    block(width: 100%, height: k * LIGNE, spacing: 0pt, for i in range(k) {
      place(top + left, dy: (i + 1) * LIGNE - 0.4pt, line(length: 100%, stroke: 0.4pt + GUIDE))
    })
  }
}))
