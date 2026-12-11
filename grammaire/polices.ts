// Récupère Zen Maru Gothic (SIL Open Font License) dans `.polices/`, pour composer le livre
// de grammaire en gothique arrondie là où Hiragino Maru Gothic (macOS) n'existe pas.
//
//   bun grammaire/polices.ts
//
// Idempotent : un fichier déjà présent n'est pas retéléchargé. Jamais bloquant : sans réseau, le
// livre compile quand même, avec la police de repli (cf. `JP-ROND`, grammaire/lib/blocs.typ).
// `.polices/` est gitignoré : 11 Mo de fontes n'ont rien à faire dans l'historique.
import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const DOSSIER = join(import.meta.dir, "..", ".polices");
const SOURCE = "https://raw.githubusercontent.com/google/fonts/main/ofl/zenmarugothic";
const GRAISSES = ["Regular", "Medium", "Bold"];

mkdirSync(DOSSIER, { recursive: true });
for (const g of GRAISSES) {
  const nom = `ZenMaruGothic-${g}.ttf`;
  const cible = join(DOSSIER, nom);
  if (existsSync(cible)) continue;
  try {
    const r = await fetch(`${SOURCE}/${nom}`);
    if (!r.ok) throw new Error(`HTTP ${r.status}`);
    writeFileSync(cible, new Uint8Array(await r.arrayBuffer()));
    console.log(`${nom} → .polices/`);
  } catch (e) {
    console.warn(`${nom} indisponible (${(e as Error).message}) : police de repli.`);
  }
}
