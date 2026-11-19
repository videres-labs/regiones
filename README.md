# regiones

Public data republished in small files so an app can fetch only what it needs. Named after the
*regiones* Augustus divided Rome into. Two datasets:

- **OMI** (`v1/manifest.json`, below): Italy's real estate market data by zone, as the Agenzia
  delle Entrate's Osservatorio del Mercato Immobiliare publishes it, one file per municipality.
- **Issuers** (`v1/issuers/manifest.json`, [below](#issuers)): the bonds of states, regions and
  local authorities, and international bodies, by ISIN, from ESMA's FIRDS and GLEIF.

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
export isn't a fraction of what it should be, and replaces the `site` branch keeping the OMI's
dataset as published (`bin/publish`, likewise, keeps the issuers'). No release is attached.

## Licences

The scripts are under the [Apache License 2.0](LICENSE).
