# BCCDC-PHL/threshold: Output

Everything is published under `--outdir`, laid out by what you want to ask:

```
<outdir>/
  summary/             all-samples results: start here
  by_sample/<id>/      everything for one sample, by stage
  by_project/<id>/     per-project reports (and by_tag/, by_sample_type/, by_platform/)
  run_info/            how the run went: Nextflow reports and provenance
  ro-crate-metadata.json   the archival provenance record (RO-Crate), with the
                           pipeline files it copies: README.md, main.nf,
                           nextflow.config, nextflow_schema.json, samplesheet.csv
```

Publishing is an allowlist (`conf/modules.config`): a process publishes only if
it has a rule there, so intermediates such as the alignment BAMs stay in the
work directory. File names inside `by_sample/<id>/` keep the sample id, so they
stay identifiable if you move them.

## `summary/`

- `sample_summary.csv` - one row per sample, with the key results of every
  stage (read QC, dehosting, species check, assembly QC, alignment QC,
  speccheck). The best single file to open first.
- `multiqc/` - the all-samples [MultiQC](http://multiqc.info/) report
  (`multiqc_report.html`, `multiqc_data/`, `multiqc_plots/`).
- `speccheck/` - speccheck's `report.csv`, `report.full.csv` and `report.html`:
  each assembled isolate against the QC criteria for its species.
- `failed_tasks.tsv` - the tasks that failed and were skipped: process, tag
  (the sample), exit status, attempts and work directory. Header only when
  nothing failed. See [failures](usage.md#failures-dont-stop-the-run).
- `stage_tables/` - the per-stage tables behind `sample_summary.csv`, one row
  per sample: `dehost_summary.tsv`, `depth_summary.tsv`, `species_check_summary.tsv`,
  `assembly_summary.tsv` (isolates) and `alignment_summary.tsv` (isolates with
  a reference). A table only exists if its stage produced rows.

## `by_sample/<id>/`

Only the stages that ran for the sample are present.

| Directory             | Contents                                                                                                                                                       |
| --------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `reads_qc/fastqc/`    | FastQC reports, `_raw` (before trimming) and `_final` (after dehosting)                                                                                        |
| `reads_qc/fastp/`     | fastp reports (Illumina), trimming and final pass                                                                                                              |
| `reads_qc/fastplong/` | fastplong reports (Nanopore)                                                                                                                                   |
| `dehost/`             | `<id>.dehost.stats.tsv`; the reads themselves only on request (`--publish_dehosted_reads`, or the samplesheet column)                                          |
| `depth/`              | `<id>.naive_depth.tsv`: raw and clean bases, target size and where it came from, naive raw and clean depth, duplication rate                                   |
| `species_id/`         | `<id>.species_check.tsv`, the verdict against the samplesheet (header + one row: read it by column name); `<id>.sylph_pooled.tsv`, the profile speccheck reads |
| `species_id/sylph/`   | the sylph profile                                                                                                                                              |
| `species_id/kraken2/` | kraken2 reports, one per database, when `--kraken2_db` is set                                                                                                  |
| `assembly/`           | `<id>.contigs.fa` (and `<id>.contigs.reoriented.fa` for Nanopore when dnaapler succeeded), `<id>.genome_size.txt`                                              |
| `assembly/quast/`     | the full QUAST report                                                                                                                                          |
| `assembly/checkm2/`   | CheckM2 output, with `--checkm2_db`                                                                                                                            |
| `assembly/busco/`     | BUSCO short summaries, with `--busco_db`                                                                                                                       |
| `alignment/`          | riker metrics (coverage, alignment, GC bias, insert size for paired Illumina) for isolates with a reference                                                    |
| `speccheck/`          | `<id>.speccheck.csv`, the sample's speccheck result                                                                                                            |

## `by_<field>/<value>/`

For each field in `--multiqc_group_by` (default `project_id`), each value gets a
MultiQC report, a `sample_summary.csv` filtered to its samples, and speccheck's
report over just those samples (`speccheck/`: `report.csv`, `report.full.csv`,
`report.html`, only for groups with at least one speccheck result; for a
project with `--project_speccheck_overrides` also `speccheck_criteria.csv`, the
criteria its samples were judged against):

```
by_project/<project_id>/    project_id-<value>_multiqc_report.html, sample_summary.csv, speccheck/
by_tag/<tag>/               likewise; each tag of a sample is its own group
by_sample_type/<type>/      likewise
by_platform/<platform>/     likewise
```

These hold reports only. The sample data stays in `by_sample/`, so nothing is
duplicated; a group's `sample_summary.csv` lists which samples to look at.

## `run_info/`

- `pipeline_info/` - Nextflow's execution report, timeline, trace and DAG,
  `params_<timestamp>.json`, `sample_manifest.tsv` (the samples as the pipeline
  read them), and `threshold_software_mqc_versions.yml` (tool versions).
- `provenance/` - [BCCDC-PHL pipeline provenance](https://github.com/BCCDC-PHL/pipeline-provenance-schema):
  one `<sample>_provenance.yml` per sample plus `run_provenance.yml`.

## The RO-Crate (`ro-crate-metadata.json`)

A [Workflow Run RO-Crate](https://www.researchobject.org/workflow-run-crate/)
written by nf-prov: the run, its inputs, parameters, tools and the published
output files, in a standard form meant to outlive the pipeline. It is verbose
on purpose. Day to day, use `run_info/provenance/` (BCCDC-PHL's own format, one
record per sample with the sha256 of each input and output); the crate is the
archival counterpart.

It sits at the outdir root, with copies of the pipeline's `README.md`,
`main.nf`, `nextflow.config`, `nextflow_schema.json` and the samplesheet beside
it, so it is self-contained. nf-prov only records files inside the crate's
directory and copies those files into it, so the crate cannot be tucked into a
subdirectory without losing the outputs: in a comparable run the crate listed 77
files at the root but only 21 from `run_info/`.

## Adding a new process

Give it a `publishDir` in `conf/modules.config` if its results should be kept,
under `by_sample/${meta.id}/<stage>/` for per-sample files. Without a rule
nothing is published. For an all-samples table, write it with `collectFile` to
`summary/stage_tables/`.
