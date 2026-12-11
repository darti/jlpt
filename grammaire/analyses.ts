// Jetons d'analyse et lexiques des leçons, pour le livre de grammaire.
//
//   bun grammaire/analyses.ts        # → grammaire/.analyses.json (gitignoré)
//
// Typst ne peut pas exécuter le TypeScript de l'app, et le découpage d'une analyse en pastilles
// (`breakTokens`, src/lib/dict.ts) est une heuristique de 80 lignes — listes fermées d'adverbes
// et d'adjectifs, sous-blocs de dérivation, particules détachées. La réécrire en Typst donnerait
// deux découpages qui divergeraient en silence : le livre et l'app montreraient des pastilles
// différentes pour la même phrase. On exécute donc LE code de l'app, et Typst ne fait que composer.
//
// Le fichier produit est un sous-produit de compilation, jamais commité (comme
// kanji/.chapitres.json) : `bun run livre:grammaire` le régénère avant chaque composition, il
// ne peut donc pas être périmé. Il vit sous la racine parce que `json()` de Typst y résout.
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { breakTokens, type AnalysisToken } from "../src/lib/dict.ts";

type Noeud = Record<string, unknown>;
export interface Entree { mot: string; lecture: string; sens: string | null }

export const SORTIE = join(import.meta.dir, ".analyses.json");

// --- lexique -----------------------------------------------------------------------------------
// Le vocabulaire d'une leçon = les mots que ses exemples écrivent avec leur lecture dans la
// décomposition : 「健康（けんこう）« santé »」. Le sens est la glose qui SUIT IMMÉDIATEMENT la
// lecture ; quand une flèche s'intercale (「走る（はしる）→走っている « ている = … »」), la glose
// porte sur la FORME, pas sur le mot — on prend alors le sens du dictionnaire du projet.
//
// Mesuré sur les 593 mots des 227 exemples : 336 glosés sur place, 226 par le dictionnaire, 31
// sans sens — surtout des verbes en する (練習する) dont seul le nom (練習) est au dictionnaire,
// d'où le second essai sans する. Un mot sans sens s'imprime quand même : sa lecture reste utile.
const PAIRE = /([一-鿿々ぁ-んァ-ンー]*[一-鿿々][一-鿿々ぁ-んァ-ンー]*)（([ぁ-んァ-ンー]+)）(\s*«\s*([^»]*?)\s*»)?/g;

export function motsDe(analyse: string[], sensDico: (mot: string) => string | null): Entree[] {
  const out: Entree[] = [];
  for (const ligne of analyse) {
    for (const m of ligne.matchAll(PAIRE)) {
      // 「の際（のさい）」 : la décomposition colle le génitif au mot ; il n'en fait pas partie.
      const colle = /^の[一-鿿々]/.test(m[1]) && m[2].startsWith("の");
      const mot = colle ? m[1].slice(1) : m[1];
      // 「に応じて」「とは限らない」「の最中」 : une particule en tête signale une EXPRESSION
      // grammaticale — un point de la leçon, pas un mot de vocabulaire.
      if (/^[にをとのでがはも]+[一-鿿々]/.test(mot)) continue;
      const lecture = colle ? m[2].slice(1) : m[2];
      // Une glose qui porte un « = » explique une FORME (« ＝た＋以上 = du moment que »), pas le
      // mot : elle irait mal dans un glossaire, on lui préfère le dictionnaire.
      const surPlace = m[4] && !/[=＝]/.test(m[4]) ? m[4] : null;
      const sens = surPlace || sensDico(mot) || (mot.endsWith("する") ? sensDico(mot.slice(0, -2)) : null);
      out.push({ mot, lecture, sens: sens || null });
    }
  }
  return out;
}

// Un mot rencontré dans plusieurs exemples n'apparaît qu'une fois ; on garde le premier sens
// non vide. Ordre : celui des lectures (gojūon), comme un glossaire — c'est ainsi qu'on le cherche.
export function dedoublonner(entrees: Entree[]): Entree[] {
  const vus = new Map<string, Entree>();
  for (const e of entrees) {
    const deja = vus.get(e.mot);
    if (!deja) vus.set(e.mot, { ...e });
    else if (!deja.sens && e.sens) deja.sens = e.sens;
  }
  return [...vus.values()];
}

export function lexique(entrees: Entree[]): Entree[] {
  return dedoublonner(entrees).sort((a, b) => a.lecture.localeCompare(b.lecture, "ja") || a.mot.localeCompare(b.mot, "ja"));
}

export function construire(exemples: Noeud[], lecons: Noeud[], mots: Noeud[]) {
  const dico = new Map<string, string>();
  for (const w of mots) {
    const d = w["schema:description"];
    if (typeof d === "string" && d && !dico.has(w["schema:name"] as string)) dico.set(w["schema:name"] as string, d);
  }
  const sensDico = (m: string) => dico.get(m) ?? null;

  const analyses: Record<string, AnalysisToken[]> = {};
  const parPoint = new Map<string, Entree[]>();
  for (const e of exemples) {
    const an = e["jlpt:analysis"];
    if (!Array.isArray(an)) continue;
    analyses[e["@id"] as string] = breakTokens(an.join(" · "));
    const p = e.illustrates as string;
    parPoint.set(p, [...(parPoint.get(p) ?? []), ...motsDe(an as string[], sensDico)]);
  }

  // Mots de chaque POINT : le bas de la fiche en donne la définition, pour lire les exemples
  // sans aller chercher le vocabulaire en fin de leçon. Ordre d'APPARITION, pas gojūon : ce sont
  // des notes de bas de page, qu'on lit en suivant la phrase.
  const points: Record<string, Entree[]> = {};
  for (const [p, es] of parPoint) points[p] = dedoublonner(es);

  const lexiques: Record<string, Entree[]> = {};
  for (const l of lecons) {
    if (l["jlpt:track"] !== "gram") continue;
    lexiques[l["@id"] as string] = lexique(((l.covers as string[]) ?? []).flatMap((p) => parPoint.get(p) ?? []));
  }
  return { analyses, lexiques, points };
}

if (import.meta.main) {
  const g = (n: string) => JSON.parse(readFileSync(join(import.meta.dir, `../data/graph/${n}.jsonld`), "utf8"))["@graph"];
  const out = construire(g("example"), g("lesson"), g("word"));
  writeFileSync(SORTIE, JSON.stringify(out));
  const n = Object.values(out.lexiques).reduce((s, l) => s + l.length, 0);
  console.log(`${Object.keys(out.analyses).length} analyses, ${n} entrées de lexique → ${SORTIE}`);
}
