#include "haraon.h"

#include <stdio.h>
#include <stdlib.h>

BOOL fileToMem(const char* file_name, struct OpenFile* open_file){
        //open input file
        verbose("Opening %s\n", file_name);

        FILE* f1 = fopen(file_name,"rb");
        if(f1 == NULL) {
                fprintf(stderr, "Could not open %s\n", file_name);
                return FALSE;
        }

        /* obtain file size: */
        fseek (f1, 0, SEEK_END);
        long f1_size = ftell (f1);
        rewind (f1);
        if(f1_size < 0) {
                fprintf(stderr, "Could not determine size of %s\n", file_name);
                fclose(f1);
                return FALSE;
        }

        /* copy file to memory */
        unsigned char* file1 = (unsigned char*) malloc((size_t) f1_size);
        if(file1 == NULL) {
                fprintf(stderr, "Could not allocate memory for input file size %ld\n", f1_size);
                fclose(f1);
                return FALSE;
        }
        size_t read_bytes = fread((void*) file1, 1, (size_t) f1_size, f1);
        if(read_bytes != (size_t) f1_size) {
                fprintf(stderr, "Could not copy input file into memory: %zu %ld\n",
                        read_bytes, f1_size);
                free(file1);
                fclose(f1);
                return FALSE;
        }

        /* close input files */
        fclose(f1);

        //file opened successfully
        open_file->file = file1;
        open_file->size = (int) f1_size;
        verbose("Successfully copied file to memory location: %p\n",
                (void*) open_file->file);
        return TRUE;
}

BOOL memToFile(const char* file_name, char* content, unsigned long size,
               BOOL append){
        FILE* f1 = NULL;
        if(!append) {
                f1 = fopen(file_name,"wb");
        }
        else{
                f1 = fopen(file_name,"ab");
        }

        if(f1 == NULL) {
                fprintf(stderr, "Could not open %s\n", file_name);
                return FALSE;
        }

        size_t bytes_written = fwrite(content, sizeof(char), size, f1);
        if(bytes_written != size) {
                fclose(f1);
                fprintf(stderr, "Could not copy memory to output file: %zu %lu\n",
                        bytes_written, size);
                return FALSE;
        }

        /* close input files */
        fclose(f1);
        return TRUE;
}
