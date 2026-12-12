import { describe, expect, test } from "bun:test";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { dedoublonner, lexique, motsDe } from "./analyses.ts";

// Le livre de grammaire se compose depuis `data/graph/` et rien d'autre. Comme
// pour le cahier de kanji, ce fichier garde les deux bouts de la chaîne :
//   1. le contrat de données dont les fiches dépendent — vérifiable partout ;
//   2. la compilation — seulement là où `typst` existe (la CI n'a que bun).

const RACINE = join(import.meta.dir, "..");
const graphe = (nom: string) =>
  JSON.parse(readFileSync(join(RACINE, "data/graph", `${nom}.jsonld`), "utf8"))["@graph"] as Record<
    string,
    unknown
  >[];

describe("contrat de données du livre de grammaire", () => {
  const lecons = graphe("lesson").filter((l) => l["jlpt:track"] === "gram");
  const points = new Map(graphe("gram").map((g) => [g["@id"] as string, g]));
  const exemples = graphe("example");

  test("16 leçons, toutes leurs arêtes `covers` mènent à un point existant", () => {
    expect(lecons.length).toBe(16);
    const morts = lecons.flatMap((l) => (l.covers as string[]).filter((c) => !points.has(c)));
    expect(morts).toEqual([]);
  });

  test("chaque point a une forme et un sens — c'est l'en-tête de la fiche", () => {
    const muets = [...points.values()].filter((g) => !g["jlpt:form"]);
    expect(muets.map((g) => g["@id"])).toEqual([]);
  });

  test("mesure : 212 des 222 points de leçon ont un exemple, et aucun point d'annexe", () => {
    // Test de MESURE. Une fiche sans exemple n'est pas une erreur (les quatre
    // formes de base de la leçon 1 se montrent par leur construction), mais
    // c'est une fiche sans auto-test : si le compte monte, REMONTER ce nombre.
    // Si un exemple arrive sur un point d'annexe, c'est qu'il mérite une leçon.
    const couverts = new Set(lecons.flatMap((l) => l.covers as string[]));
    const illustres = new Set(exemples.map((e) => e.illustrates as string));
    expect(couverts.size).toBe(222);
    expect([...couverts].filter((c) => illustres.has(c)).length).toBe(212);
    expect([...illustres].filter((i) => !couverts.has(i))).toEqual([]);
  });

  test("chaque exemple porte phrase, traduction et décomposition", () => {
    const creux = exemples.filter(
      (e) => !e["jlpt:jp"] || !e["schema:description"] || !Array.isArray(e["jlpt:analysis"]),
    );
    expect(creux.map((e) => e["@id"])).toEqual([]);
  });
});

describe("lexique de fin de leçon", () => {
  const dico = new Map([["走る", "courir"], ["練習", "exercice"]]);
  const sens = (m: string) => dico.get(m) ?? null;

  test("la glose qui suit la lecture est le sens ; après une flèche, c'est le dictionnaire", () => {
    const e = motsDe(["健康（けんこう）« santé »→健康のために « but »", "走る（はしる）→走っている « ている = habituel »"], sens);
    expect(e).toEqual([
      { mot: "健康", lecture: "けんこう", sens: "santé" },
      { mot: "走る", lecture: "はしる", sens: "courir" },
    ]);
  });

  test("une glose qui explique une forme (« = ») n'est pas un sens de mot", () => {
    expect(motsDe(["以上（いじょう）« ＝た＋以上 = puisque »"], sens)[0].sens).toBeNull();
  });

  test("un verbe en する prend le sens de son nom ; une expression à particule n'est pas un mot", () => {
    expect(motsDe(["練習する（れんしゅうする）→練習すれば « si on s'entraîne »"], sens)[0].sens).toBe("exercice");
    expect(motsDe(["に応じて（におうじて）« selon »"], sens)).toEqual([]);
    // Génitif collé au mot ET à sa lecture : on le décolle des deux.
    expect(motsDe(["の際（のさい）« lors de »"], sens)).toEqual([{ mot: "際", lecture: "さい", sens: "lors de" }]);
  });

  test("bas de fiche : dédoublonné, dans l'ordre d'apparition", () => {
    const d = dedoublonner([
      { mot: "家", lecture: "いえ", sens: "maison" },
      { mot: "雨", lecture: "あめ", sens: null },
      { mot: "雨", lecture: "あめ", sens: "pluie" },
    ]);
    expect(d.map((e) => [e.mot, e.sens])).toEqual([["家", "maison"], ["雨", "pluie"]]);
  });

  test("dédoublonné, premier sens non vide gardé, rangé par lecture", () => {
    const l = lexique([
      { mot: "雨", lecture: "あめ", sens: null },
      { mot: "家", lecture: "いえ", sens: "maison" },
      { mot: "雨", lecture: "あめ", sens: "pluie" },
    ]);
    expect(l).toEqual([
      { mot: "雨", lecture: "あめ", sens: "pluie" },
      { mot: "家", lecture: "いえ", sens: "maison" },
    ]);
  });
});

// ⚠ Le compte de pages dépend des POLICES installées (cf. kanji/book.test.ts) :
// calibré avec Libertinus + Noto CJK. Un écart d'une ou deux pages sur une autre
// machine n'est pas une régression — recomposer le commit précédent avec les
// mêmes polices avant de toucher au nombre.
describe("composition du livre de grammaire", () => {
  const dispo = spawnSync("typst", ["--version"], { encoding: "utf8" }).status === 0;

  test.if(dispo)(
    "347 pages portrait 92 × 163, 20 signets de premier niveau, mise en page convergente",
    () => {
      const sortie = join(mkdtempSync(join(tmpdir(), "grammaire-")), "grammaire.pdf");
      // Les pastilles et lexiques sont produits par le code de l'app : même étape que
      // `bun run livre:grammaire`, sans quoi `json()` échoue sur un fichier absent.
      expect(spawnSync("bun", ["grammaire/analyses.ts"], { cwd: RACINE }).status).toBe(0);
      // Police arrondie : non bloquant hors ligne (repli), mais le compte de pages est calibré avec.
      spawnSync("bun", ["grammaire/polices.ts"], { cwd: RACINE });
      const r = spawnSync("typst", ["compile", "--root", ".", "--font-path", ".polices", "grammaire/book.typ", sortie], {
        cwd: RACINE,
        encoding: "utf8",
      });
      expect(r.stderr).not.toContain("error:");
      // Les renvois de page (index, auto-tests) viennent de `query` : une mise
      // en page qui ne converge pas peut les laisser faux, sans erreur.
      expect(r.stderr).not.toContain("did not converge");
      expect(r.status).toBe(0);
      expect(existsSync(sortie)).toBe(true);

      const b = readFileSync(sortie, "latin1");
      const boite = b.match(/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]/);
      expect([Math.round(Number(boite?.[1])), Math.round(Number(boite?.[2]))]).toEqual([261, 462]);
      expect(b.match(/\/Type *\/Page[^s]/g)?.length).toBe(347);
      // 16 leçons + mode d'emploi, sommaire, annexe, index.
      expect(Number(b.match(/\/Outlines[\s\S]{0,200}?\/Count (\d+)/)?.[1])).toBe(20);
    },
    180_000,
  );

  test.if(!dispo)("typst absent : compilation non vérifiée ici", () => {
    expect(dispo).toBe(false);
  });
});
