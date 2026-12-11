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

// --- composition des pastilles ------------------------------------------------
// Les pastilles ne sont PLUS posées en ligne dans un paragraphe : le livre
// compose ses rangées lui-même. Deux défauts du placement en ligne :
//   * une pastille est une boîte insécable — 「手伝う→手伝ってください」 sous son
//     sens prenait toute la largeur, et ses voisines partaient à la ligne ;
//   * chaque pastille avait SA hauteur (un sens sur une ligne, un autre sur
//     trois) : la rangée ondulait, et l'œil lisait des cases dépareillées.
// Désormais : chaque pastille a une largeur PLAFONNÉE — au-delà, le japonais
// comme le sens passent à la ligne À L'INTÉRIEUR — puis on remplit les rangées
// en mesurant, et toutes les pastilles d'une rangée prennent la hauteur de la
// plus haute, contenu centré.
#let PASTILLE-MAX = 34mm     // largeur utile maximale d'une pastille
#let GLOSE-MIN = 9mm         // en deçà, le sens se casserait mot à mot
#let ECART = 1.1mm           // entre deux pastilles, en ligne comme en colonne
#let INSET = (x: 1.4mm, y: 1mm)

// Contenu d'une pastille composé à la largeur `w` : japonais annoté en haut,
// sens dessous. Les boîtes de furigana sont jointes par un espace de largeur
// nulle : le japonais se coupe entre deux caractères, jamais dans un mot annoté.
#let _jp-texte(texte, t, lectures) = boites-annotees(
  texte,
  lectures: lectures + lectures-de-lignes((t.jp,)),
  taille: P(6.2), taille-lecture: P(3.5),
  encre: white, encre-lecture: white.transparentize(15%),
  police: JP-SANS,
)
#let _jp(t, lectures) = _jp-texte(sans-lectures(t.jp), t, lectures)

// Le japonais d'une pastille trop large se coupe d'abord APRÈS LA FLÈCHE d'une
// dérivation (「手伝う→」/「手伝ってください」) : c'est la frontière de sens. Chaque
// morceau reste insécable s'il tient ; sinon seulement, il se coupe entre deux
// caractères — mieux qu'un débordement, pire que 「…くだ/さい」 évité ailleurs.
#let _jp-coupe(t, lectures, w) = {
  let morceaux = sans-lectures(t.jp).split("→")
  let n = morceaux.len()
  morceaux.enumerate().map(((i, m)) => {
    let texte = if i + 1 < n { m + "→" } else { m }
    let bs = _jp-texte(texte, t, lectures)
    if measure(bs.join()).width <= w { box(bs.join()) } else { bs.join(sym.zws) }
  }).join(sym.zws)
}
#let _glose(t) = text(size: P(4.2), fill: white, weight: "bold")[#t.gloss]
#let _note(t) = text(size: P(4.5), fill: INK-SOFT, style: "italic")[#t.gloss]

#let _contenu(t, lectures, w) = {
  set par(leading: 0.35em, justify: false)
  if t.role == "note" { return block(width: w, align(center, _note(t))) }
  stack(dir: ttb, spacing: 0.7mm,
    block(width: w, align(center, par(leading: 0.6mm, _jp-coupe(t, lectures, w)))),
    if t.gloss != "" { block(width: w, align(center, _glose(t))) },
  )
}

// Largeur utile retenue pour une pastille : celle du japonais sur une ligne, ou
// celle du sens s'il est plus large, sans dépasser le plafond.
#let _largeur(t, lectures) = {
  if t.role == "note" { return calc.min(measure(_note(t)).width, PASTILLE-MAX) }
  let wj = measure(_jp(t, lectures).join()).width
  let wg = if t.gloss == "" { 0pt } else { measure(_glose(t)).width }
  calc.min(calc.max(wj, calc.min(wg, calc.max(wj, GLOSE-MIN, PASTILLE-MAX * 0.75))), PASTILLE-MAX)
}

#let analyse(tokens, lectures: (:)) = if tokens.len() > 0 {
  block(width: 100%, spacing: 2mm, layout(dispo => {
    // 1. mesurer chaque pastille à sa largeur retenue
    let items = tokens.map(t => {
      let w = _largeur(t, lectures)
      (t: t, w: w, h: measure(_contenu(t, lectures, w)).height)
    })
    // 2. remplir les rangées
    let rangees = ()
    let rangee = ()
    let x = 0pt
    for it in items {
      let large = it.w + 2 * INSET.x
      if rangee.len() > 0 and x + ECART + large > dispo.width {
        rangees.push(rangee)
        rangee = ()
        x = 0pt
      }
      x += (if rangee.len() > 0 { ECART } else { 0pt }) + large
      rangee.push(it)
    }
    if rangee.len() > 0 { rangees.push(rangee) }
    // 3. composer : une hauteur par rangée. Une rangée PLEINE est justifiée — le
    // reliquat est réparti entre ses pastilles, qui s'alignent alors à droite
    // comme des cases. Pas la dernière rangée, ni une rangée trop creuse : une
    // pastille seule étirée sur toute la largeur ne ressemble plus à rien.
    stack(dir: ttb, spacing: ECART, ..rangees.enumerate().map(((i, r)) => {
      let h = calc.max(..r.map(it => it.h))
      let occupe = r.map(it => it.w + 2 * INSET.x).sum() + ECART * (r.len() - 1)
      let reste = dispo.width - occupe
      let bonus = if i + 1 < rangees.len() and r.len() > 1 and reste < dispo.width * 0.3 { reste / r.len() } else { 0pt }
      stack(dir: ltr, spacing: ECART, ..r.map(it => box(
        width: it.w + 2 * INSET.x + bonus,
        height: h + 2 * INSET.y,
        inset: INSET,
        radius: 1.1mm,
        fill: if it.t.role == "note" { luma(232) } else { ROLES.at(it.t.role, default: ROLES.noun).couleur },
        align(center + horizon, _contenu(it.t, lectures, it.w + bonus)),
      )))
    }))
  }))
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
