//
// Reading SPECIES_CHECK's one-line table (column order: see bin/check_species.py
// and the seed header in species_id.nf).
//
// Functions only (no workflow), so they can be tested on their own.
//

// The species name to pick thresholds and BUSCO lineages by: the group's
// canonical species when the top result is in a species group (a Shigella
// flexneri / E. coli pool is judged as E. coli), else the top hit's own species
// name. null when there isn't one. `cols` is the line split on tabs.
def checkedOrganism(List cols) {
    def group_species = cols.size() > 24 ? cols[24] : 'NA'
    def name = (group_species && group_species != 'NA') ? group_species : cols[6]
    return (name && name != 'NA') ? name : null
}
