#import "/kanji/lib/theme.typ": INK, INK-SOFT, RULE, GUIDE, ACCENT, P, rule
#import "/kanji/lib/theme.typ": JP-SERIF as _CAHIER-SERIF

// --- polices : japonais en gothique ARRONDIE (丸ゴシック) ----------------------
// Le cahier de kanji reste en mincho : c'est la forme de référence d'un
// caractère qu'on apprend à TRACER. Ici on LIT, sur un écran e-ink : la maru
// gothic, à chasse régulière et sans déliés, reste nette en petit corps — les
// furigana à 6 pt et les pastilles blanches sur fond de couleur en profitent
// le plus.
//
// Cascade, glyphe par glyphe : le latin reste en Libertinus ; le japonais prend
// Hiragino Maru Gothic (fournie avec macOS), sinon Zen Maru Gothic (OFL),
// récupérée dans `.polices/` par `bun grammaire/polices.ts` — jamais commitée.
// Faute des deux, on retombe sur les polices du cahier : le livre compile
// toujours, il n'est simplement plus arrondi.
#let JP-ROND = ("Hiragino Maru Gothic ProN", "Zen Maru Gothic", "M PLUS Rounded 1c")
#let JP-SERIF = ("Libertinus Serif",) + JP-ROND + _CAHIER-SERIF.slice(1)
#let JP-SANS = JP-SERIF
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
        let ch = query(selector(heading.where(level: 1)).before(here()))
        grid(
          columns: (1fr, auto),
          align: (left + horizon, right + horizon),
          text(size: P(3.9), fill: INK-SOFT, font: JP-SANS, tracking: 0.08em,
            if ch.len() > 0 { upper(ch.last().body) } else { [] }),
          text(size: P(5), fill: ACCENT, font: JP-SANS, weight: "bold")[#n],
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

// --- système typographique ---------------------------------------------------
// Trois signes, et rien d'autre : le SURTITRE (capitales espacées, en accent)
// dit où l'on est ; le TITRE (gothique grasse) dit ce que c'est ; le FILET
// d'accent, court, ferme l'en-tête. Plus aucun titre souligné pleine largeur :
// c'est ce qui donnait au livre l'air d'un document de traitement de texte.
#let surtitre(txt, encre: ACCENT) = text(
  size: P(4.3), fill: encre, font: JP-SANS, weight: "bold", tracking: 0.1em, upper(txt),
)
#let filet = line(length: 9mm, stroke: 1.4pt + ACCENT)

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
  // Une lecture plus large que sa base DÉBORDE sur les voisins, d'au plus une
  // demi-kana de chaque côté — la règle de composition japonaise (肩付き /
  // 中付き). Une boîte qui prenait la largeur de la lecture écartait les kanji :
  // 「いくら考 えても」, avec un trou après 考 lu かんが.
  let boite(base, lecture) = box(context {
    let b = text(size: taille, fill: encre, font: police)[#base]
    let wb = measure(b).width
    let r = if lecture == none { none } else { text(size: taille-lecture, fill: encre-lecture)[#lecture] }
    let wr = if r == none { 0pt } else { measure(r).width }
    let w = calc.max(wb, wr - taille-lecture)
    stack(
      dir: ttb,
      spacing: 0.4mm,
      box(width: w, height: h-lecture, if r != none { place(center + bottom, box(width: wr, r)) }),
      box(width: w, align(center, b)),
    )
  })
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
  box(inset: (x: 1.5mm, y: 0.9mm), radius: 1.1mm, fill: couleur, context {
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

// --- définitions en bas de page ------------------------------------------------
// Les mots des exemples de la fiche, définis en pied de page comme des notes :
// on lit l'exemple sans aller chercher le vocabulaire en fin de leçon.
//
// ⚠ `v(1fr)` AVANT le bloc, pas une position lue : la place restante est DONNÉE
// par la mise en page. Lire `here().position().y` rendait la hauteur dépendante
// de la position, et la pagination ne convergeait plus (« layout did not
// converge ») — les renvois de pages des auto-tests n'étaient plus garantis.
// Si la fiche déborde, le bloc tombe en bas de sa DERNIÈRE page.
//
// Un PARAGRAPHE et non des colonnes : `columns` dans un bloc de hauteur libre
// ne répartit rien — tout tombait dans la première colonne, le bloc mesurait le
// double, et sur une page pleine il partait en haut de la page suivante.
#let definitions(mots) = if mots.len() > 0 {
  v(1fr)
  block(width: 100%, breakable: false, above: 2mm, below: 0pt, {
    line(length: 100%, stroke: 0.4pt + GUIDE)
    v(1mm)
    surtitre("Vocabulaire de la page", encre: INK-SOFT)
    v(0.6mm)
    set text(size: P(4.5))
    set par(leading: 0.45em, justify: false)
    mots.map(e => [#box[#text(size: P(5.2))[#e.mot]#h(0.6mm)#text(fill: INK-SOFT)[#e.lecture]]#h(0.8mm)#if e.sens == none { text(fill: INK-SOFT)[—] } else { e.sens }]).join([#h(1.2mm)#text(fill: RULE)[·]#h(1.2mm)])
  })
}
