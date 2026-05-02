# The Messenger Matters — Minimal Replication Package

A self-contained replication package for all tables and figures in:

> Angrist, N. and Anabwani, G. (2026), *"The Messenger Matters: Behavioral
> Responses to Sex Education in a Cluster Randomized Trial"*, **PNAS Nexus**.

This uses a school-level dataset and a Stata script to reproduce every published table and figure in the main manuscript.

## Quick start

```bash
# Stata
cd messenger_matters_school_only
stata -b do messenger_matters_school.do

write the same set of files to `output/`:

```
output/
├── tables/
│   ├── table1.{tex,md}    Manuscript Table 1 - Student Beliefs
│   ├── table2.{tex,md}    Manuscript Table 2 - Beliefs Shift as Intended
│   └── table3.{tex,md}    Manuscript Table 3 - Pregnancy Treatment Effects
├── figures/
│   ├── figure1.{pdf}   Manuscript Figure 1 (Panels A and B)
│   └── figure2.{pdf}   Manuscript Figure 2

```

## Folder layout

```
messenger_matters/
├── README.md                              this file
├── messenger_matters_school.do            Stata replication script 
├── data/
│   └── messenger_matters_school.dta       
└── output/
    ├── tables/    table{1,2,3}.{tex,pdf}
    ├── figures/   figure{1,2}.{pdf,png}
```

## The dataset (`data/messenger_matters_school.dta`)

Since treatment is randomised at the school level and outcomes are aggregated
to school × outcome cells with weights = girls per non-missing outcome,
school-level WLS gives mathematically identical OLS coefficients to
individual-level OLS. For Table 3's logistic specifications, grouped binomial
logit (using successes and trials per school) gives identical coefficients
to individual-level logit.

- **Tables 1 and 2 (OLS / WLS):**
  ```stata
  reg <outcome>_mean Peer Teacher i.school_region i.school_type [aweight=<n>], robust
  ```
  weighted by `n_tot_post` (post-intervention beliefs), `n_tot_end` (12-month
  beliefs in `tot`), or `n_end` (12-month relative-risk indices).

- **Table 3 OLS:**
  ```stata
  reg fromschool_preg_pct treat Teacher $controls i.school_region i.school_type [aweight=n_obj], robust
  ```

- **Table 3 Logistic** (grouped binomial GLM):
  ```stata
  glm fromschool_pregnancy_sum treat Teacher $controls i.school_region i.school_type, family(binomial n_obj) link(logit) robust
  ```

- **Subgroups:** All Girls (no filter), Junior Girls (`school_type == 1`),
  Rural Girls (`school_region != 4`).

- **Figures 1A, 1B:** kernel density of girls-only school-level outcome means
  by `school_arms`. Panel B trimmed to 2.5/97.5 percentile.

- **Figure 2:** CDF of `fromschool_pregnancy_mean × 100` for `school_type == 1`
  schools, by `school_arms`.

## Dependencies

**Stata** (`messenger_matters_school.do`): Stata 14+ recommended.
Auto-installs three SSC packages on first run: `estout`, `cdfplot`, `grc1leg`.

## Citation

If you use this replication package, please cite the paper:

> Angrist, N. and Anabwani, G. (2026). The Messenger Matters: Behavioral
> Responses to Sex Education in a Cluster Randomized Trial. *PNAS Nexus*.
