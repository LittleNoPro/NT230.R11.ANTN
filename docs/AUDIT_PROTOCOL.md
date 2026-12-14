# Manual label audit protocol

Goal: measure where submitted verdicts differ from the v1 source labels (`webshell` for a collection file and
`benign` for an application file), with separate estimates for the five sampling strata below.

## Current status

All **300 submitted verdicts for 150 files** were scored. Each pair shared 50 files and had Cohen’s κ = 1.00.
The paired verdicts differed from the v1 source label for 3/25 sampled GAT false negatives, 1/50 randomly sampled
source-labelled webshells, and 0/25 in each remaining stratum. The [scored results](../results/label_audit.json)
give counts and Wilson intervals by stratum. Interpret the agreement as a property of the submitted sheets.
Blinding and reviewer independence are procedural assumptions. The counts apply to these v1 strata, and the
classifier metrics in v2 continue to use their source labels.
The [human labels](../data/audit/human_labels.csv) give the consensus verdict for each historical v1 audit ID.
The reviewer sheets in this checkout are blank templates. Each published label represents two matching
submitted verdicts.

The three completed originals are preserved byte-for-byte in the private handover, with 100 verdicts per
reviewer. The [verification record](../results/audit_verification.json) gives the SHA-256 of each original,
the pairwise counts and the result of rescoring the original sheets against the v1 key.

Cohen’s κ is `(p_o − p_e) / (1 − p_e)`, where `p_o` is observed agreement and `p_e` is expected agreement
from the two reviewers’ label frequencies. Each pair agreed on 50/50 shared files, so `p_o = 1.00` and κ is
1.00 for every pair. The expected agreements were 0.5032 (Tu–Vu), 0.5800 (Tu–Duc) and 0.5128 (Vu–Duc).
Those agreements compare the reviewers with each other. The four source-label disagreements compare their
consensus with the source labels.

An automated assistant must not fill named reviewers' sheets or present automated labels as independent human
decisions. `sample` refuses to overwrite existing sheets. `score` rejects incomplete sheets before opening the key.

The raw copies are intentionally not in Git. After recovering the v1 corpus and checking its sample hashes,
run `python src/label_audit.py restore` to restore the exact 150 blinded `.txt` copies without resampling or
overwriting sheets. The program reads the mapping internally and prints no labels, sources or strata.

## What was prepared (`python src/label_audit.py sample`)
* 150 files, sampled with a fixed seed from five strata:

  | Stratum | n | Pool |
  |---|---|---|
  | GAT false negatives (webshells GAT misses, mean p < 0.5 over clean_group + cross_source seeds) | 25 | 41 |
  | GAT false positives (benign files GAT flags) | 25 | 117 |
  | Risky benign (benign with at least one critical call) | 25 | 58 |
  | Random webshells | 50 | 3,143 |
  | Random benign | 25 | 22,031 |

* Each file is copied, under a random id, to `samples/audit/A###.txt`. The `.txt` extension and the location
  outside the web root mean the copy is never interpreted as PHP. `samples/` is not in git.
* Each auditor has a sheet `data/audit/sheet_<name>.csv` with 100 files. Every file is reviewed by exactly two of
  the three auditors (pairs rotate: Tu–Vu, Vu–Duc, Duc–Tu).
* **Blinding:** the sheets show only the id. **Do not open `data/audit/audit_key.csv`** (it holds the current label,
  the source and the stratum) until all three sheets are complete.

## Safety
* Open the files only in a text editor or viewer (VS Code, `less`) inside the analysis VM. Never `php` them,
  never copy them into a web root, never rename them to `.php`.
* Some files contain encoded payloads. Do not decode and run them. Read the code statically.

## How to judge one file
Use the definitions in `docs/LABEL_GUIDE.md`. Ask: *if this file appeared on a production web server, would it give
a remote party control the site owner did not intend?*

| Column | Values |
|---|---|
| `verdict` | `webshell`, `benign` or `unsure` (lower case) |
| `case` | optional, the confusable-case number from the label guide: `1` benign with risky capability, `2` webshell without dangerous built-ins, `3` payload hidden in data, `4` fragment/helper from a kit, `5` variant; or `clear` |
| `notes` | one short phrase, e.g. "phpinfo only", "c99 variant", "installer step", "CSS emitter from kit" |

Rules:
* A helper shipped inside a webshell kit that does nothing malicious on its own (config, CSS/JS emitter,
  `phpinfo()`, a database class) is `benign`, case `4`.
* An obfuscated blob whose decoded content you cannot see statically, wrapped in `eval`, is `webshell`, case `3`.
* A legitimate admin feature (backup, installer, file manager inside a CMS) protected by the application's own
  authentication is `benign`, case `1`.
* Use `unsure` only when you cannot decide after reading it. Do not guess.
* Expect 1–2 minutes per file, so about 2–3 hours per auditor. Work independently and do not discuss files until all
  sheets are filled.

## After all three sheets are filled
```bash
cd src && python label_audit.py score
```
This checks that every row has a valid verdict and writes:
* `data/audit/audit_result.csv`: final audit label per file (agreement, otherwise `disagree`).
* `results/label_audit.json`: Cohen's κ per auditor pair and the per-stratum label-error rate with Wilson 95% CIs.
* `results/tables/label_audit.tex`: the table for the report.

Disagreements: meet, discuss each `disagree` file, and write the agreed verdict to `data/audit/adjudication.csv`
(columns `audit_id,verdict`). Then run `score` again.
