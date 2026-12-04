//
// End-of-run report of the tasks that gave up.
//
// Per-sample steps use errorStrategy 'ignore' once their retries are spent (see
// conf/base.config), so one sample's failure doesn't stop the run - and so a
// failure is quiet unless it is reported. Nextflow's trace file records every
// attempt of every task; this reads it and lists the tasks whose last attempt
// failed: process, tag (the sample, usually), exit status, attempts, work
// directory.
//
// Functions only (no workflow), so they can be tested on their own.
//

// Task rows of a trace file (a tab-separated text with a header line), as maps.
def parseTrace(String text) {
    def lines = text.readLines().findAll { line -> line.trim() }
    if (lines.size() < 2) {
        return []
    }
    def header = lines[0].split('\t', -1) as List
    return lines.drop(1).collect { line ->
        def cells = line.split('\t', -1) as List
        [header, cells].transpose().collectEntries { pair -> [(pair[0]): pair[1]] }
    }
}

// The tasks that gave up: for each task name, its last attempt, if it failed.
// A task that failed and was then retried successfully is not listed.
def failedTasks(List rows) {
    return rows
        .groupBy { row -> row.name }
        .values()
        .collect { attempts -> attempts.max { row -> row.task_id as Integer } }
        .findAll { last -> last.status == 'FAILED' }
        .sort { row -> [row.process, row.tag] }
        .collect { last ->
            [
                process : last.process.tokenize(':').last(),
                tag     : last.tag ?: 'NA',
                exit    : last.exit,
                attempts: last.attempt ?: 'NA',
                workdir : last.workdir ?: 'NA',
            ]
        }
}

def failedTasksTsv(List tasks) {
    def rows = tasks.collect { task -> [task.process, task.tag, task.exit, task.attempts, task.workdir].join('\t') }
    return (['process\ttag\texit_status\tattempts\twork_dir'] + rows).join('\n') + '\n'
}
