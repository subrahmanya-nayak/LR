#!/usr/bin/env python

import pyfastx
import re
import os
import concurrent.futures
import argparse

POLYA_PATTERN = re.compile(r'(A{5,50}.{1,5})$')

def remove_polyA(seq):
    match = POLYA_PATTERN.search(seq)
    return seq[:match.start()] if match else seq

def convert_rna_to_dna(seq):
    return seq.upper().replace('U', 'T')

def process_chunk(records, chunk_id):
    output_file = "chunk_{}_processed.fastq".format(chunk_id)
    with open(output_file, "w") as out:
        for name, seq, qual in records:
            trimmed_seq = remove_polyA(seq)
            trimmed_seq = convert_rna_to_dna(trimmed_seq)
            trimmed_qual = qual[:len(trimmed_seq)]
            out.write("@{}\n{}\n+\n{}\n".format(name, trimmed_seq, trimmed_qual))
    return output_file

def chunk_fastq(file_path, chunk_size):
    fq = pyfastx.Fastq(file_path)
    chunk = []
    chunk_id = 0
    for i, read in enumerate(fq):
        name = read.name
        seq = read.seq
        qual = read.qual
        chunk.append((name, seq, qual))
        if len(chunk) == chunk_size:
            yield (chunk_id, chunk)
            chunk = []
            chunk_id += 1
    if chunk:
        yield (chunk_id, chunk)

def main(input_file, output_file, chunk_size=10000, threads=4):
    output_files = []
    with concurrent.futures.ProcessPoolExecutor(max_workers=threads) as executor:
        futures = []
        for chunk_id, chunk in chunk_fastq(input_file, chunk_size):
            futures.append(executor.submit(process_chunk, chunk, chunk_id))
        for future in concurrent.futures.as_completed(futures):
            output_files.append(future.result())

    # Merge all chunk outputs into final output
    with open(output_file, "w") as out:
        for f in sorted(output_files):
            with open(f) as chunk_file:
                out.write(chunk_file.read())
            os.remove(f)  # Clean up

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Parallel polyA trimming using pyfastx and concurrent.futures")
    parser.add_argument("input_file", help="Input FASTQ file (can be .gz)")
    parser.add_argument("output_file", help="Final output FASTQ file")
    parser.add_argument("--chunk_size", type=int, default=10000, help="Number of reads per chunk")
    parser.add_argument("--threads", type=int, default=4, help="Number of parallel processes")
    args = parser.parse_args()

    main(args.input_file, args.output_file, args.chunk_size, args.threads)

