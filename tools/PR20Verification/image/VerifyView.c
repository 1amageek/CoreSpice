/* Invoke only on an isolated, locally linked test library. The SDK handle
   owns the loaded bytes. Check the image, address, alignment and extent before
   any comparison. Never retain the borrowed pointer across cs_osdi_close. */
#include "OSDIPrecisionProcess.h"
#include "OSDICompilerPrecision.h"
#include <dlfcn.h>
#include <mach-o/getsect.h>
#include <mach-o/loader.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>

static int verify(cs_osdi_library *library, const char *image, FILE *expected, uint64_t size) {
    const unsigned char *view = NULL;
    uint64_t length = 0;
    cs_osdi_error error = {0};
    int status = cs_osdi_precision_program_view(library, 0, size, &view, &length, &error);
    if (status) {
        fprintf(stderr, "view %d %s\n", status, error.detail);
        return 1;
    }
    if (!view || length != size || (uintptr_t)view % 8) return 2;
    Dl_info info = {0};
    struct stat requested, loaded;
    if (!dladdr(view, &info) || !info.dli_fname || !info.dli_fbase ||
        stat(image, &requested) || stat(info.dli_fname, &loaded) ||
        requested.st_dev != loaded.st_dev || requested.st_ino != loaded.st_ino) return 3;
    unsigned long bytes = 0;
    const struct mach_header_64 *header = info.dli_fbase;
    if (header->magic != MH_MAGIC_64 ||
        getsectiondata(header, "__TEXT", "__osdipr1", &bytes) != view || bytes != size) return 4;
    CSOsdiPrecisionProgramHeader program;
    cs_osdi_descriptor_info_record descriptor = {0};
    if (length < sizeof(program) || cs_osdi_descriptor_count(library) != 1 ||
        cs_osdi_descriptor_info(library, 0, &descriptor, &error)) return 15;
    memcpy(&program, view, sizeof(program));
    if (program.descriptor_index != 0 || descriptor.nodes != program.raw_node_count ||
        descriptor.states != program.native_state_count) {
        fprintf(stderr, "descriptor mismatch: nodes %u/%u states %u/%u\n",
                descriptor.nodes, program.raw_node_count, descriptor.states, program.native_state_count);
        return 16;
    }
    unsigned char chunk[65536];
    for (uint64_t offset = 0; offset < length;) {
        size_t n = length - offset < sizeof(chunk) ? length - offset : sizeof(chunk);
        if (fread(chunk, 1, n, expected) != n || memcmp(chunk, view + offset, n)) return 5;
        offset += n;
    }
    if (fgetc(expected) != EOF || ferror(expected)) return 6;
    if (cs_osdi_precision_program_view(library, 0, size - 1, &view, &length, &error)
            != CS_OSDI_RESOURCE_LIMIT || view || length) return 7;
    if (cs_osdi_precision_program_view(library, 1, size, &view, &length, &error)
            != CS_OSDI_INVALID_ARGUMENT || view || length) return 8;
    return 0;
}

int main(int argc, char **argv) {
    if (argc != 3) return 9;
    struct stat file;
    if (stat(argv[2], &file) || !S_ISREG(file.st_mode) || file.st_size < 248 ||
        file.st_size > INT64_C(2147483648)) return 10;
    FILE *expected = fopen(argv[2], "rb");
    if (!expected) return 11;
    cs_osdi_library *library = NULL;
    cs_osdi_limits limits = {1, 1048576, 1048576};
    cs_osdi_error error = {0};
    int result = cs_osdi_open(argv[1], &limits, &library, &error);
    if (result) {
        fprintf(stderr, "open %d %s\n", result, error.detail);
        result = 12;
    } else {
        result = verify(library, argv[1], expected, (uint64_t)file.st_size);
        if (cs_osdi_close(library, &error)) result = 13;
    }
    if (fclose(expected)) result = 14;
    return result;
}
