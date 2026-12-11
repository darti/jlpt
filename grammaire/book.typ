// 文法 — Leçons de grammaire JLPT N3, pour reMarkable Paper Pro Move.
//
//   typst compile --root . grammaire/book.typ grammaire/grammaire.pdf
//
// `--root .` n'est pas optionnel : le livre lit `/data/graph/*.jsonld` et
// réemploie la segmentation des furigana de `/kanji/lib/data.typ`.

#import "lib/data.typ": *
#import "lib/blocs.typ": *
#import "lib/pages.typ": *

#set document(
  title: "文法 — Leçons de grammaire JLPT N3",
  description: "Les 16 leçons de grammaire du projet, une fiche par point, avec exemples annotés et zones d'écriture.",
)

#show: apply-theme

#show heading.where(level: 1): it => block(spacing: 2mm, text(size: P(9), weight: "bold", it.body))
#show heading.where(level: 2): it => block(above: 0mm, below: 1.5mm, text(weight: "bold", it.body))

#page-titre
#pagebreak()
#mode-emploi
#pagebreak()
#sommaire
#pagebreak()

#for c in CHAPTERS {
  ouverture(c)
  pagebreak()
  for g in c.points {
    fiche(g, lecon: c.numero)
    pagebreak()
  }
  auto-test(c)
  pagebreak()
  if c.lexique.len() > 0 {
    vocabulaire(c)
    pagebreak()
  }
}

#annexe
#pagebreak()
#index-formes
