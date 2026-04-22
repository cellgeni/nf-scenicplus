#!/usr/bin/env nextflow
nextflow.enable.dsl=2

include { SCENICPLUS } from './workflows/scenicplus'

workflow {
    SCENICPLUS()
}
