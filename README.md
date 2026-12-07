# regiones

Public data republished in small files so an app can fetch only what it needs. Named after the
*regiones* Augustus divided Rome into. Four datasets:

- **OMI** (`v1/manifest.json`, below): Italy's real estate market data by zone, as the Agenzia
  delle Entrate's Osservatorio del Mercato Immobiliare publishes it, one file per municipality.
- **Issuers** (`v1/issuers/manifest.json`, [below](#issuers)): the bonds of states, regions and
  local authorities, and international bodies, by ISIN, from ESMA's FIRDS and GLEIF.
- **ISTAT's municipalities** (`v1/istat/manifest.json`, [below](#istats-municipalities)): Italy's
  municipalities by cadastral code, their names, provinces and regions as ISTAT lists them.
- **ISTAT's FOI** (`v1/istat/foi/manifest.json`, [below](#istats-foi)): Italy's consumer price
  index for blue- and white-collar households without tobacco, month by month from 1996.

**Source: «Agenzia delle Entrate – OMI».** The OMI's data is licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
([Forniture dati OMI](https://www.agenziaentrate.gov.it/portale/web/guest/schede/fabbricatiterreni/omi/forniture-dati-omi));
so is this dataset ([LICENSE-DATA](LICENSE-DATA)). It is not published nor endorsed by the
Agenzia delle Entrate. The quotations are the OMI's ranges of values per square metre for a zone
and a building type, not an appraisal of any property.

## OMI: what it holds

Served at `https://portfoliai-labs.github.io/regiones/v1/`:

- `manifest.json`: the source, the licence, what was changed, each row's columns, the semesters
  and years held, the building types' names, and every municipality's file with its SHA-256 and
  the municipality's name, province and region as the OMI writes them (enough for a picker).
- `municipalities/<code>.json`, by the municipality's codice catastale (Milan: `F205`): its
  OMI zones and their quotations (sale and rent, minimum and maximum, EUR per square metre of a
  gross `L` or net `N` surface) for every semester held, the perimeters of its latest semester,
  and its yearly sales (NTN) by segment.

What was changed from the Agenzia's files: rearranged by municipality; perimeters only of each
municipality's latest semester, simplified within about 3 m (Douglas-Peucker) and written as
integer millionths of a degree, each point as its difference from the one before; amounts as the
files give them. The layout is documented in praedium's
`praedium/domain/countries/italy_omi_dataset.py`, which writes and reads it.

## OMI: reading it

1. Fetch `manifest.json`; refuse a `format` other than 1.
2. For each municipality you need, fetch its `path` and keep it with its `sha256`.
3. Later, fetch the manifest again and only the files whose `sha256` changed.

A row is an array in the order `columns` gives. A ring of a perimeter is a flat list of
integers `[x0, y0, dx1, dy1, ...]`: longitude and latitude in millionths of a degree, each point
after the first as its difference from the one before.

Each release also attaches the whole dataset as a `.tar.gz`
([Releases](https://github.com/portfoliai-labs/regiones/releases)), the older semesters' too.

## OMI: publishing (maintainers)

After a new OMI release is downloaded and loaded by praedium (its `italy_omi` job):

```sh
DATABASE__URL=postgresql+asyncpg://... bin/publish ../praedium
```

It exports the dataset from praedium's database, checks it holds no tax code, publishes it to
the `site` branch (one commit, no history: GitHub Pages serves it) and attaches it to a release
named after its latest semester. The Agenzia's own zips are never published: their names carry
the downloader's tax code.

## Issuers

The bonds whose issuer is a state (a BTP, a Bund, a US Treasury), a region or local authority
(a German Land, a municipality) or an international body (the EU, the EIB, the World Bank), by
ISIN: what a tax regime tells a government's debt apart by (Italy taxes it at 12.5%, not 26%).

**Sources: ESMA FIRDS and GLEIF.** The debt instruments and their issuer's LEI are ESMA's
Financial Instruments Reference Data System's
([FIRDS](https://registers.esma.europa.eu/publication/searchRegister?core=esma_registers_firds)),
whose reproduction is authorised provided the source is acknowledged
([ESMA's legal notice](https://www.esma.europa.eu/legal-notice)); who each issuer is, GLEIF's
LEI data ([CC0 1.0](https://www.gleif.org/en/meta/lei-data-terms-of-use)). This dataset is CC BY
4.0 ([LICENSE-DATA](LICENSE-DATA)): cite it as «ESMA FIRDS; GLEIF». It is not published nor
endorsed by ESMA or GLEIF, and it is no tax advice.

Served at `https://portfoliai-labs.github.io/regiones/v1/issuers/`:

- `manifest.json`: the format, the day it was made, the sources and their terms, the licence,
  what was changed, the types, the counts (by type, and `with_country`) and every prefix's file
  with its SHA-256 and count.
- `isins/<prefix>.json`, by the ISIN's first two characters (`IT`, `XS`, `EU`): its ISINs by
  their issuer's type (`sovereign`, `sub_sovereign`, `supranational`), sorted; and (format 2)
  `countries`, a state's or a region's ISINs by its state's ISO 3166 alpha-2 code (its LEI's
  legal address, GLEIF's), codes and ISINs sorted. An international body's bond has no country
  (its seat is no state whose debt it is). The prefix only shards the files: it says nothing of
  who issued a bond, nor of its state (a Peruvian bond may be under `US`).

How it is made: GLEIF's entities filed as a government's (`RESIDENT_GOVERNMENT_ENTITY`: a
`STATE_GOVERNMENT` or `LOCAL_GOVERNMENT` sub-category is a region's or local authority's, any
other a state's) or an international organisation's, plus the EU, the EFSF and the EBRD (GLEIF
files them as companies); then every debt instrument (CFI code `D`) FIRDS files under their
LEIs, live or matured. An ISIN that isn't listed is not known to be a public issuer's: a
company's, or one FIRDS doesn't know (a bond traded on no EU venue, or issued after the day the
dataset was made). Whether a state is on Italy's white list is not checked here: its country
lets a reader check it. The rule is mercurius' (`python -m mercurius.issuers_dataset`), the same
its server applies.

Reading it: fetch the manifest, refuse a `format` other than 2 (format 1 had no `countries`),
fetch the prefixes of the ISINs you hold, and fetch one again only when its `sha256` changes.

Publishing (maintainers), from the public registers, no key needed:

```sh
bin/publish-issuers ../mercurius [--dry-run]
```

It exports with mercurius, checks every file holds only ISINs of its prefix and that the
export isn't a fraction of what it should be, and replaces the `site` branch keeping the other
datasets as published (`bin/publish`, likewise, keeps the issuers'). No release is attached.

## ISTAT's municipalities

Italy's municipalities in force by their codice catastale (Belfiore code, as the OMI's files are
named): each one's name in Italian, its province's abbreviation and its region, as ISTAT lists
them: what fiscus searches and answers on the server, so the app's local mode names a
municipality exactly as the server does (the OMI's own names are abbreviated, without accents, of
older provinces).

**Source: «ISTAT».** [Codici dei comuni, delle province e delle
regioni](https://www.istat.it/classificazione/codici-dei-comuni-delle-province-e-delle-regioni/);
ISTAT's contents are licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
([ISTAT's legal notes](https://www.istat.it/note-legali/)); so is this dataset
([LICENSE-DATA](LICENSE-DATA)): cite it as «ISTAT». It is not published nor endorsed by ISTAT.
What was changed: only the code, the Italian name (*Denominazione in italiano*), the province
(*Sigla automobilistica*) and the region of each municipality, sorted by code, each region's name
written once.

Served at `https://portfoliai-labs.github.io/regiones/v1/istat/`:

- `manifest.json`: the format, the day it was made, the source and its terms, the attribution,
  the licence, what was changed, the count and the file (`path`, `sha256`, `count`, `size`).
- `municipalities.json`: `columns` (`code`, `name`, `province`, `region_code`), `regions` (each
  region's name by ISTAT's code) and `municipalities`, one row per municipality in the columns'
  order, sorted by code. Some 7,900 rows, 260 KB (80 KB compressed).

Reading it: fetch the manifest, refuse a `format` other than 1, fetch the file and keep it with
its `sha256`, fetch it again only when that changes. A code the OMI has and ISTAT doesn't is a
municipality merged into another since (Albaredo Arnaboldi, `A134`, into Campospinoso Albaredo):
the OMI's files keep its older semesters.

Publishing (maintainers), from ISTAT's list, no key needed:

```sh
bin/publish-municipalities ../fiscus [--dry-run]
```

It exports with fiscus (`python -m fiscus.municipalities_dataset`, the adapter fiscus loads the
list with), checks the file is the manifest's, every code a cadastral one listed once and that
the list isn't a fraction of Italy's, and replaces the `site` branch keeping the other datasets
as published (`bin/publish`, `bin/publish-issuers` and `bin/publish-foi` keep this one likewise;
it keeps `v1/istat/foi/`). No release is attached.

## ISTAT's FOI

Italy's FOI index (*prezzi al consumo per le famiglie di operai e impiegati*), national, general,
without tobacco: the index Italian law names to revalue a purchase price (TUIR art. 68). Every
month ISTAT publishes from January 1996, each in the base it was published in (1995, 2010, 2015,
2025 = 100), exactly as fiscus stores it and computes a sale's revaluation from, so the app's
local mode revalues with the same months as the server. The months before 1996 and how the bases
are linked are fiscus-lib's (its `lib/tables/it/foi.json`), not here.

**Source: «ISTAT».** [I.Stat](https://esploradati.istat.it/databrowser/), the SDMX flow
`DCSP_FOI1B2025`; ISTAT's contents are licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
([ISTAT's legal notes](https://www.istat.it/note-legali/)); so is this dataset
([LICENSE-DATA](LICENSE-DATA)): cite it as «ISTAT». It is not published nor endorsed by ISTAT.
What was changed: only the national monthly general index without tobacco, each month with its
base, sorted by month, values without trailing zeros.

Served at `https://portfoliai-labs.github.io/regiones/v1/istat/foi/`, its own manifest (the
municipalities' `v1/istat/manifest.json` is unchanged):

- `manifest.json`: the format, the day it was made, the source and its terms, the attribution,
  the licence, what was changed, the count, the `first` and `latest` month and the file (`path`,
  `sha256`, `count`, `size`).
- `foi.json`: `columns` (`month`, `base_year`, `value`) and `months`, one row per month in the
  columns' order, sorted: `["2026-10", 2025, "105.4"]`, the value as decimal text. Some 370 rows,
  9 KB.

Reading it: fetch the manifest, refuse a `format` other than 1, fetch the file and keep it with
its `sha256`, fetch it again only when that changes (ISTAT publishes a month mid-next month).

Publishing (maintainers), from ISTAT's SDMX service, no key needed:

```sh
bin/publish-foi ../fiscus [--dry-run]
```

It exports with fiscus (`python -m fiscus.foi_dataset`, the adapter fiscus loads the index with),
checks the file is the manifest's, every month from 1996 present once and in order, each in a
known base, and that the series isn't cut short, and replaces the `site` branch keeping the other
datasets as published (the other scripts keep this one likewise). No release is attached.

## Licences

The scripts are under the [GNU Affero General Public License v3.0 only](LICENSE).
