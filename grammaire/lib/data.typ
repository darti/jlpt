// Lecture du graphe pour le livre de grammaire — DIRECTE, comme le cahier de
// kanji : `data/graph/` est la source, aucun fichier dérivé ne s'intercale.
//
// ⚠ Même piège Typst que `kanji/lib/data.typ` : un chaînage `.méthode()` en
// DÉBUT DE LIGNE n'est pas rattaché au `#let` et s'imprime comme du markup.
// Toute chaîne multiligne est entre parenthèses.

// La segmentation des furigana est CELLE du cahier de kanji, importée et non
// recopiée : deux implémentations du même algorithme finiraient par diverger.
#import "/kanji/lib/data.typ": f, lst, name, gloss, segments-furigana

#let _g(nom) = json("/data/graph/" + nom + ".jsonld").at("@graph")

#let GRAM = _g("gram").filter(g => f(g, "@type") == "jlpt:GrammarPoint")
#let EXAMPLES = _g("example").filter(e => f(e, "@type") == "jlpt:Example")

#let GRAM-BY-ID = {
  let m = (:)
  for g in GRAM { m.insert(f(g, "@id"), g) }
  m
}

#let EXAMPLES-BY-POINT = {
  let m = (:)
  for e in EXAMPLES {
    let p = f(e, "illustrates")
    m.insert(p, m.at(p, default: ()) + (e,))
  }
  m
}

// --- analyses et lexiques -----------------------------------------------------
// Produits par `bun grammaire/analyses.ts`, qui exécute le découpage de l'APP
// (`breakTokens`, src/lib/dict.ts) : le livre montre les mêmes pastilles que le
// cours. `bun run livre:grammaire` le lance avant chaque composition.
// ⚠ Typst ne sait pas tester l'existence d'un fichier : sans cette étape, la
// compilation échoue sur `json()` — c'est voulu, un livre sans analyses serait
// un livre amputé qui compile en silence.
#let _AN = json("/grammaire/.analyses.json")
#let ANALYSES = _AN.analyses
#let LEXIQUES = _AN.lexiques
#let MOTS-DU-POINT = _AN.points
#let mots-de(g) = MOTS-DU-POINT.at(f(g, "@id"), default: ())
#let tokens-de(e) = ANALYSES.at(f(e, "@id"), default: ())

#let form(g) = f(g, "jlpt:form", default: "")
#let structure(g) = f(g, "jlpt:structure")
#let level(g) = f(g, "jlpt:level")
#let alt-forms(g) = lst(f(g, "jlpt:altForm"))
#let examples-for(g) = EXAMPLES-BY-POINT.at(f(g, "@id"), default: ())

// --- lectures propres à un exemple -------------------------------------------
// La décomposition de chaque exemple écrit ses mots avec leur lecture :
// 「治る（なおる）→治れば…」. C'est une lecture RELUE, attachée à CETTE phrase —
// meilleure que le dictionnaire, qui ne connaît souvent un kanji isolé que par
// son on : sans elle, 治る s'annotait じ. Elle est consultée en premier.
//
// Le mot et sa lecture partagent leur okurigana (治る／なおる, 合格する／
// ごうかくする) : on retire le kana commun en fin, puis en tête (お茶／おちゃ),
// et on ne garde que ce qui reste ENTIÈREMENT en kanji — le seul cas où la
// lecture se pose sans ambiguïté au-dessus de la base.
#let _PAIRE = regex("([一-鿿々ぁ-んァ-ンー]+)（([ぁ-んー]+)）")
#let _TOUT-KANJI = regex("^[一-鿿々]+$")

// Rend une LISTE de paires (base tout en kanji, lecture). Un mot qui mêle kanji
// et kana (立ち上がる／たちあがる) se découpe sur ses kana intérieurs, qui
// figurent tels quels dans la lecture : 立→た, 上→あ. Sans ce découpage, 上
// retombait sur le dictionnaire et s'annotait うえ.
#let _aligner(mot, lecture) = {
  let m = mot.clusters()
  let l = lecture.clusters()
  while m.len() > 0 and l.len() > 0 and m.last() == l.last() { m = m.slice(0, -1); l = l.slice(0, -1) }
  while m.len() > 0 and l.len() > 0 and m.first() == l.first() { m = m.slice(1); l = l.slice(1) }
  if m.len() == 0 or l.len() == 0 { return () }
  let base = m.join()
  if base.match(_TOUT-KANJI) != none { return ((base, l.join()),) }
  // Runs alternés kanji / kana → motif ^(.+?)ち(.+?)$ appliqué à la lecture.
  let runs = ()
  for c in m {
    let k = c.match(_TOUT-KANJI) != none
    if runs.len() > 0 and runs.last().k == k {
      runs.at(runs.len() - 1) = (k: k, s: runs.last().s + c)
    } else { runs.push((k: k, s: c)) }
  }
  if runs.any(r => not r.k and r.s.match(regex("^[ぁ-んー]+$")) == none) { return () }
  let motif = "^" + runs.map(r => if r.k { "(.+?)" } else { r.s }).join() + "$"
  let res = l.join().match(regex(motif))
  if res == none { return () }
  let kanjis = runs.filter(r => r.k)
  kanjis.enumerate().map(((i, r)) => (r.s, res.captures.at(i)))
}

#let lectures-de-lignes(lignes) = {
  let m = (:)
  for ligne in lignes {
    for c in ligne.matches(_PAIRE) {
      for (base, lu) in _aligner(c.captures.at(0), c.captures.at(1)) {
        if not (base in m) { m.insert(base, lu) }
      }
    }
  }
  m
}
#let lectures-de(e) = lectures-de-lignes(lst(f(e, "jlpt:analysis")))

// Texte d'un jeton sans ses lectures inline : 「健康（けんこう）」→「健康」.
#let sans-lectures(s) = s.replace(regex("（[^）]*）"), "")

// --- chapitres --------------------------------------------------------------
// Les 16 leçons `track: gram`, dans l'ordre `jlpt:order` — celui que l'app
// enseigne. Contrairement au cahier de kanji (ordonné par nombre de traits), ce
// livre EST le compagnon de l'app : même progression, même groupement.
#let LESSONS = (
  _g("lesson").filter(l => f(l, "jlpt:track") == "gram").sorted(key: l => f(l, "jlpt:order", default: 0))
)

#let CHAPTERS = LESSONS.enumerate().map(((i, l)) => (
  numero: i + 1,
  id: f(l, "@id"),
  lexique: LEXIQUES.at(f(l, "@id"), default: ()),
  titre: name(l),
  points: lst(f(l, "covers")).filter(id => id in GRAM-BY-ID).map(id => GRAM-BY-ID.at(id)),
))

// Points du référentiel qu'aucune leçon ne couvre : ni exemple ni place dans la
// progression. Ils vont en annexe, en référence compacte — les inventer dans un
// chapitre serait décider à la place de l'auteur où ils s'enseignent.
#let COVERED = {
  let s = (:)
  for c in CHAPTERS { for g in c.points { s.insert(f(g, "@id"), true) } }
  s
}
#let ANNEXE = GRAM.filter(g => not (f(g, "@id") in COVERED))

#let NIVEAUX = ("N3", "N4", "N5", none)
#let annexe-par-niveau(n) = ANNEXE.filter(g => level(g) == n).sorted(key: g => form(g))

#let POINTS = CHAPTERS.map(c => c.points.len()).sum()

// Clé d'index : la forme sans le tilde ni les parenthèses d'appoint, pour que
// 〜たら se range à た et （さ）せる à さ. Le point de code des kana suit l'ordre
// gojūon, ce qui suffit à un index de cette taille.
#let cle-index(s) = {
  let out = s
  for c in ("〜", "～", "（", "）", "(", ")", " ") { out = out.replace(c, "") }
  out
}

// L'ordre se prouve à la compilation : une leçon vide, ou un point sans
// exemple dans une leçon, ne lève rien à l'écran — la fiche serait juste creuse.
#assert(CHAPTERS.len() == 16, message: "leçons de grammaire : " + str(CHAPTERS.len()) + " au lieu de 16")
#for c in CHAPTERS {
  assert(c.points.len() > 0, message: "leçon vide : " + c.titre)
}
