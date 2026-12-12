# 文法 — livre de leçons de grammaire pour reMarkable Paper Pro Move

Un PDF de **346 pages** au format **92 × 163 mm** — la dalle exacte du Paper Pro Move, affichée
plein écran sans marge grise. Composé avec **Typst**, depuis `data/graph/`.

    bun run livre:grammaire       # → grammaire/grammaire.pdf

c'est-à-dire :

    bun grammaire/polices.ts      # Zen Maru Gothic → .polices/ (une fois ; gitignoré)
    bun grammaire/analyses.ts     # pastilles d'analyse + lexiques → grammaire/.analyses.json
    typst compile --root . --font-path .polices grammaire/book.typ grammaire/grammaire.pdf

## Typographie

Le latin est en Libertinus ; le **japonais en gothique arrondie** (丸ゴシック) : Hiragino Maru
Gothic sur macOS, sinon Zen Maru Gothic (OFL), récupérée par `polices.ts`. Sans réseau ni l'une
ni l'autre, le livre compile avec les polices du cahier — il n'est plus arrondi, c'est tout. Le
cahier de kanji, lui, reste en mincho : on y apprend à tracer, et le mincho montre les traits.

Trois signes structurent chaque page : un **surtitre** (capitales espacées, en accent) dit où l'on
est, le **titre** (gras) dit ce que c'est, un **filet** d'accent court ferme l'en-tête. Le pied de
page porte la leçon et le numéro. Les furigana sont posés par le paquet **`rubby`** (Typst Universe,
`@preview/rubby:0.10.2`, téléchargé par Typst à la première compilation). Une lecture plus
large que sa base élargit la base. rubby **place** la lecture sans réserver de hauteur : chaque
caractère porte une bande vide de 1,5 lecture au-dessus de lui. Base et lecture sont mesurées
sur le **cadre idéographique** (0,88 em / −0,12 em) : avec le cadre par défaut de Typst (hauteur
des capitales), la lecture mordait sur le haut des kanji. rubby refuse une base déjà stylée :
la couleur de la lecture passe par une règle `show` sur sa taille.

## Ce que contient le livre

| Partie | Contenu |
|---|---|
| Liminaire | titre, mode d'emploi (avec la légende des couleurs), sommaire |
| Par leçon (16) | **panorama** des points avec leur sens ; une **fiche par point** ; un **auto-test** ; le **vocabulaire** de la leçon |
| Fiche | forme, niveau, variantes, sens, construction ; chaque exemple avec furigana (sans romaji), traduction et **l'analyse en pastilles colorées** ; en **bas de page**, la définition de tous les mots des exemples, en trois colonnes (mot avec furigana | sens), lues de haut en bas |
| Auto-test | une phrase française par point, à traduire ; le corrigé est la page de la fiche (renvoi exact) |
| Vocabulaire | tous les mots des exemples de la leçon, mot · lecture · sens, en ordre des kana |
| Annexe | les 131 points du référentiel qu'aucune leçon n'enseigne encore, par niveau |
| Index | toutes les formes → page |

Le PDF porte des **signets** (leçons, puis chaque forme, auto-test et vocabulaire) : la table des
matières de la liseuse mène directement à une fiche.

## Pourquoi ce livre n'est PAS pivoté, à l'inverse du cahier de kanji

Le cahier (`kanji/`) compose en paysage puis pivote chaque page, parce qu'une grille d'écriture
veut de la largeur — et le paie : un bloc pivoté ne coule pas, le cahier doit se paginer à la main.
Ici on **lit** : une colonne de 82 mm est une page de poche, et le texte coule naturellement.

## Les pastilles viennent du code de l'app

L'analyse d'un exemple est découpée en jetons colorés par rôle (nom, particule, verbe,
adjectif い/な, adverbe) par `breakTokens()` dans `src/lib/dict.ts` — la même fonction que
`visualBreak()`, qui rend les pastilles du cours et du corrigé. `grammaire/analyses.ts` l'exécute
et Typst ne fait que composer : un second découpage écrit en Typst finirait par diverger de l'app.

`.analyses.json` est un sous-produit gitignoré, régénéré à chaque `bun run livre:grammaire` : il ne
peut pas être périmé. Typst ne sait pas tester l'existence d'un fichier, donc **sans cette étape la
compilation échoue** — voulu : un livre sans analyses compilerait sinon en silence.

## Les pastilles sont composées en rangées, pas en ligne

Posées dans un paragraphe, les pastilles étaient des boîtes insécables de hauteurs variables : une
longue dérivation (「手伝う→手伝ってください」) prenait toute la largeur et la rangée ondulait. `analyse()`
(`lib/blocs.typ`) compose donc elle-même : largeur de pastille plafonnée (le japonais se coupe
d'abord **après la flèche**, le sens passe à la ligne), remplissage des rangées en mesurant, **une
hauteur par rangée** (celle de la plus haute), et rangées pleines **justifiées** — sauf la dernière
et celles qu'il faudrait trop étirer.

## Lexique : d'où vient le sens d'un mot

Les décompositions écrivent leurs mots avec la lecture : `健康（けんこう）« santé »`. Le sens est la
glose qui **suit immédiatement** la lecture. Trois exceptions, chacune testée :

- après une flèche (`走る（はしる）→走っている « ている = … »`) la glose porte sur la **forme** : on prend
  le sens du dictionnaire du projet (`word.jsonld`) ; un verbe en する prend celui de son nom ;
- une glose contenant `=` explique une forme, pas un mot : dictionnaire ;
- un « mot » qui commence par une particule (`に応じて`, `とは限らない`) est une expression
  grammaticale — un point de la leçon, pas du vocabulaire : écarté.

Mesuré : 513 entrées, 16 sans sens (imprimées avec leur lecture et « — »).

## Furigana

Même segmentation que le cahier (`segments-furigana`, `kanji/lib/data.typ`, importée et non
recopiée), avec un ajout : les lectures **propres à la phrase**, tirées de sa décomposition, passent
avant le dictionnaire. Celui-ci ne connaît souvent un kanji isolé que par son on — 治る s'annotait
じ. Un mot mêlant kanji et kana (`立ち上がる（たちあがる）`) se découpe sur ses kana intérieurs :
立→た, 上→あ (et non うえ).

Les furigana sont des boîtes inline de même gabarit, pas une grille : une phrase de 26 caractères
passe à la ligne dans 82 mm, et une grille ne se coupe pas.

## Pièges payés ici

- **Définitions en bas de page : la place se DONNE, elle ne se lit pas.** `v(1fr)` avant le
  bloc. Une version (des lignes d'écriture, depuis retirées) lisait `here().position().y` ; la
  hauteur dépendait alors de la position, la fiche suivante bougeait, et Typst rendait « layout
  did not converge » — renvois de pages non garantis. Le test refuse l'avertissement.
- **`columns` dans un bloc de hauteur libre ne répartit rien** : tout tombe dans la première
  colonne, le bloc mesure le double et part en haut de la page suivante. Les définitions sont un
  paragraphe.

## Vérifier

    bun test grammaire/          # contrat de données, lexique, composition (si typst est là)

Puis rendre des pages et **les regarder** :

    typst compile --root . --pages 4,13,26 --ppi 150 grammaire/book.typ /tmp/g-{p}.png

Le compte de pages (346) dépend des polices installées (calibré : Libertinus + Zen Maru Gothic).

## Téléchargement depuis l'app

Le PDF n'est pas versionné : `deploy.yml` installe Typst (release GitHub), lance
`bun run livre:grammaire`, puis `tools/copy-static.mjs` le livre en `livres/grammaire-n3.pdf`
(table `LIVRES`, que lit aussi `scripts/dev.ts`). L'accueil du Cours (`CoursHub`) porte le lien.
Le service worker sert `livres/*.pdf` en **network-first** : en cache-first, le premier
téléchargement resterait figé chez le client. L'étape est non bloquante : un échec de Typst ne
doit pas empêcher de déployer l'app.
