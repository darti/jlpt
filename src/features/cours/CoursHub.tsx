import type { CoursCategory } from "./coursSchema.ts";
import { categoryStates } from "./entityState.ts";
import type { EntityStates } from "./useEntityStates.ts";
import { TILE, H2_ACCENT } from "../../ui/styles.ts";

/** Niveau 0 : cartes de catégories (learn = ratio dérivé ; method = page conseils). */
export function CoursHub({
  categories, etats,
}: {
  categories: CoursCategory[];
  etats: EntityStates;
}) {
  return (
    <div className="flex flex-col gap-4">
      <h2 className={H2_ACCENT}>
        Cours
      </h2>
      <div className="grid gap-3 [grid-template-columns:repeat(auto-fill,minmax(210px,1fr))]">
        {categories.map((c) => {
          const s = c.kind === "learn" ? categoryStates(c, etats.fsrs, etats.today) : null;
          return (
            <a
              key={c.id}
              href={`#/cours/${c.id}`}
              className={`${TILE} flex flex-col gap-1 no-underline`}
            >
              <span className="text-fg font-bold">{c.title}</span>
              <span className="text-fg-muted text-meta">
                {s
                  ? `${s.acquis}/${s.total} acquis${s.aRevoir > 0 ? ` · ${s.aRevoir} à revoir` : ""}`
                  : "Conseils d'examen"}
              </span>
            </a>
          );
        })}
      </div>
      {/* Le livre est fabriqué par Typst au déploiement (deploy.yml) et livré par
          tools/copy-static.mjs (table LIVRES) : chemin RELATIF, l'app vit sous /jlpt/. */}
      <a
        href={LIVRE_GRAMMAIRE}
        download="JLPT-N3-grammaire.pdf"
        className={`${TILE} flex flex-col gap-1 no-underline`}
      >
        <span className="text-fg font-bold">Livre de grammaire (PDF)</span>
        <span className="text-fg-muted text-meta">
          Les 16 leçons, exemples analysés et vocabulaire, au format reMarkable Paper Pro Move
        </span>
      </a>
    </div>
  );
}

/** Chemin servi du livre — clé de `LIVRES` dans tools/copy-static.mjs. */
export const LIVRE_GRAMMAIRE = "livres/grammaire-n3.pdf";
