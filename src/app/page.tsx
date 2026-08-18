import { CATEGORIES } from "@/data/categories";
import { MAX_PLAYERS } from "@/lib/constants";

/**
 * Step 1 placeholder: a smoke test for the design tokens.
 * The real landing page is built in Step 3.
 */
export default function Home() {
  return (
    <main className="flex-1 px-5 py-12 sm:px-8 lg:px-12">
      <div className="mx-auto flex w-full max-w-5xl flex-col gap-12">
        <header className="flex flex-col gap-4">
          <span className="font-display text-2xl font-extrabold text-primary">
            kenalDekat
          </span>
          <h1 className="text-4xl leading-tight sm:text-5xl lg:text-6xl">
            Biar Makin Kenal,
            <br />
            <span className="text-primary">Biar Makin Ngena.</span>
          </h1>
          <p className="max-w-xl text-base text-muted sm:text-lg">
            Game kartu pertanyaan buat deep talk atau sekadar cari topik obrolan
            biar nggak garing. Satu room bisa sampai {MAX_PLAYERS} orang.
          </p>
          <div className="flex flex-col gap-3 pt-2 xs:flex-row">
            <button className="rounded-pill bg-primary px-8 py-4 font-display text-lg font-bold text-primary-foreground transition-transform active:scale-95">
              Buat Room
            </button>
            <button className="rounded-pill bg-secondary px-8 py-4 font-display text-lg font-bold text-secondary-foreground transition-transform active:scale-95">
              Gabung Room
            </button>
          </div>
        </header>

        <section className="flex flex-col gap-4">
          <h2 className="text-sm font-bold uppercase tracking-widest text-muted">
            Kategori Pertanyaan
          </h2>
          <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {CATEGORIES.map((category) => (
              <li
                key={category.id}
                className="rounded-card border border-border bg-surface p-5"
              >
                <span className="text-2xl" aria-hidden>
                  {category.emoji}
                </span>
                <h3 className="mt-2 text-xl">{category.label}</h3>
                <p className="text-sm text-muted">{category.description}</p>
              </li>
            ))}
          </ul>
        </section>
      </div>
    </main>
  );
}
