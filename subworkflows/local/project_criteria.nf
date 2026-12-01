//
// Per-project speccheck criteria (--project_speccheck_overrides): a project can
// have its own thresholds - typically a depth requirement, with separate short-
// and long-read values - without a copy of the whole criteria file.
//
//   --project_speccheck_overrides   CSV, project_id,overrides (one row per
//                                   project). `overrides` is a CSV in the
//                                   criteria file's columns whose rows are
//                                   layered over the default criteria (or
//                                   --speccheck_criteria) for that project's
//                                   samples: a row replaces every base row
//                                   with the same species / assembly_type /
//                                   software / field; operator `drop` removes
//                                   them (see bin/build_speccheck_criteria.py).
//
// Samples of a project not listed, and samples with no project, use the
// default criteria unchanged.
//
// Plain functions (no workflow), so they can be unit-tested
// (tests/project_criteria.nf.test) and shared by the startup checks
// (utils_nfcore_threshold_pipeline) and SPECCHECK.
//

def criteriaColumns() {
    return ['species', 'assembly_type', 'software', 'field', 'operator', 'value', 'severity', 'source', 'special_field']
}

// project_id -> overrides file (as written in the CSV), from the rows
// nf-schema's samplesheetToList returns. A project listed twice is an error
// (projectCriteriaProblems), so the last row wins here only in that case.
def parseProjectCriteria(List rows) {
    def result = [:]
    rows.each { row -> result[row[0].toString().trim()] = row[1].toString().trim() }
    return result
}

// Whether a sample's project has overrides.
def hasProjectCriteria(Map meta, Map projectCriteria) {
    return meta.project_id != null && projectCriteria.containsKey(meta.project_id.toString())
}

// Problems with --project_speccheck_overrides, checked at startup:
// [errors: [...], warnings: [...]]. `rows` are the raw CSV rows (so repeated
// projects are visible), `sample_metas` the samplesheet's meta maps. Each
// overrides file must exist and have the criteria file's columns.
def projectCriteriaProblems(List sample_metas, List rows) {
    def errors = []
    def warnings = []
    def files = [:]   // project -> distinct override files listed for it, in order
    rows.each { row ->
        def project = row[0].toString().trim()
        def path = row[1].toString().trim()
        if (!files.containsKey(project)) {
            files[project] = []
        }
        if (!(path in files[project])) {
            files[project].add(path)
        }
    }
    files.each { project, listed ->
        if (listed.size() > 1) {
            errors << "project '${project}' is listed with more than one overrides file in --project_speccheck_overrides (${listed.join(', ')}); give each project exactly one".toString()
        }
    }
    files.each { project, listed ->
        listed.each { path ->
            def csv = new File(path)
            if (!csv.isFile()) {
                errors << "the overrides file for project '${project}' in --project_speccheck_overrides does not exist: ${path}".toString()
            } else {
                def header = csv.withReader { reader -> reader.readLine() } ?: ''
                def missing = criteriaColumns() - header.split(',').collect { col -> col.trim() }
                if (missing) {
                    errors << "the overrides file for project '${project}' (${path}) is missing column(s): ${missing.join(', ')}".toString()
                }
            }
        }
    }
    def used = sample_metas.collect { meta -> meta.project_id }.findAll { p -> p }.collect { p -> p.toString() }.unique()
    def unknown = files.keySet() - used
    if (unknown) {
        warnings << "--project_speccheck_overrides lists project(s) with no samples in this samplesheet: ${unknown.join(', ')}".toString()
    }
    return [errors: errors, warnings: warnings]
}
