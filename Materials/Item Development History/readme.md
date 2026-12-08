# ESTA item development history

Working files from the development of the ESTA item pool. They document the two decisions that were taken **before** the structural-validity study (Study 3): which items were selected for web probing (Study 2), and which items were removed or reworded after a comprehension rating by two members of the research team.

The administered item lists are not stored here; they are in the online study files:

- Initial pool (51 items): `Online Study Files/2_webProbing/static/ESTAscale/items ESTA readable.xlsx`
- Studies 3 and 4 (46 items): `Online Study Files/3_factor_IRT_Analyses/static/ESTAscale/items ESTA readable_removed.xlsx`

## Timeline

| Date | Step | Evidence |
|---|---|---|
| March 2021 | Initial item pool created (51 items, six ethical theories) | file metadata of the item files |
| 13 June 2022 | Selection of 21 items for web probing and drafting of the probes | `01_probing_item_selection_2022-06-13.xlsx` |
| 1 October 2022 | Study 2 (web probing, *N* = 92) | `Analyses/2_webProbing/` |
| 14 October 2022 | Comprehension rating of all 51 items by rater 2 | `02_comprehension_ratings_rater2_2022-10-14.xlsx` |
| 20 October 2022 | Ratings of rater 1 added; proposed wording changes collected | `03_comprehension_ratings_rater1_rater2_2022-10-20.xlsx` |
| 23–24 October 2022 | Item list for Study 3 finalised: 2 items deleted after probing, 3 items removed after the rating, several items reworded | Excel change log of the Study 3 item file |
| 25 October 2022 | Study 3 (*N* = 297) | `Analyses/3_factor_IRT_Analyses/` |

## Files

### `01_probing_item_selection_2022-06-13.xlsx`
The 51 pool items with drafted comprehension / category-selection probes.

| Column | Content |
|---|---|
| `Comments / to test` | team notes, e.g. "statistisch Frage gut?" ("statistically a good question?") |
| `Comprehension / Specific Probe` | drafted probe |
| column I | 1 = item has a probe and is selected for probing; the column sum is 21 |
| auxiliary cells | number of probed items per theory and the planned sample size (`24/8*30` = 90) |

### `02_comprehension_ratings_rater2_2022-10-14.xlsx`
Independent rating of all 51 items by rater 2. Columns:

| Column | Content |
|---|---|
| `Rating Inclusion (0=no, 1=yes)` | include the item, given that lay respondents can comprehend it? |
| `Relatability to life of an individual (1-7)` | how easily an individual can relate the item to their own life |
| `Comment` | free-text comment |

### `03_comprehension_ratings_rater1_rater2_2022-10-20.xlsx`
The same rating by both raters side by side:

| Column | Content |
|---|---|
| `R1`, `R2` | inclusion and relatability ratings of rater 1 and rater 2 |
| `Comment - R1`, `Comment - R2` | comments of the two raters |
| second `left` / `right` pair | revised wording |
| `to change` | the wording changes that were adopted for Study 3 (e.g. "culturally" → "to my culture", "individually" → "for myself", "least utility" → "least amount of utility") |

## Decision rule and outcome

An item was removed only if **both** raters rated it as not to be included (inclusion = 0/0). This applied to exactly three items:

| Pool ID | Item (poles) | Inclusion R1 / R2 | Relatability R1 / R2 | Comment |
|---|---|---|---|---|
| `contractualist07` | impedes / supports political rights | 0 / 0 | 5 / 1 | "only one aspect" |
| `utilitarian05` | is (not) OK if actions can be justified by their consequences for society | 0 / 0 | 5 / 1 | "meta-level?" |
| `deontology06` | implies a / no moral obligation to act otherwise | 0 / 0 | 5 / 2 | "what would otherwise be? Compared to what?" |

Items rated 0 by only one rater were kept (`contractualist02`–`05`, `utilitarian01`, `deontology01`); some of them were reworded. `deontology07` was also rated 0 by one rater; it was deleted, but because of the web-probing results (Study 2).

## Related material

- [Item Crosswalk](../Item%20Crosswalk/): every item from the pool to the final 39-item set, including these ratings.
- [Item Deletion Log](../Item%20Deletion%20Log/): all deletions and revisions by stage and criterion.

The two raters were members of the research team; they are referred to as rater 1 and rater 2.
