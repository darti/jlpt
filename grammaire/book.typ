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
  description: "Les 16 leçons de grammaire du projet, une fiche par point, avec exemples analysés et vocabulaire.",
)

#show: apply-theme

// Les titres se composent là où ils sont appelés (`titre-section`, `fiche`) :
// le show rule ne fait que neutraliser l'espacement par défaut.
#show heading: it => block(above: 0mm, below: 0mm, it.body)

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
    fiche(g, lecon: c)
    pagebreak()
  }
  // Pas d'auto-test sans exemple à traduire (leçon 1 : les formes de base se
  // montrent par leur construction) — une page de titre seule fait défaut.
  if c.points.any(g => examples-for(g).len() > 0) {
    auto-test(c)
    pagebreak()
  }
  if c.lexique.len() > 0 {
    vocabulaire(c)
    pagebreak()
  }
}

#annexe
#pagebreak()
#index-formes
