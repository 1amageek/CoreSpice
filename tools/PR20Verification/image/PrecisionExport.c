/* The linker owns the immutable section for the lifetime of this image.
   OSDI copies the bytes while the library is open. No writable pointer or
   allocator crosses the boundary. The caller verifies the section extent,
   byte identity and descriptor before accepting the linked library. */
#include "OSDICompilerPrecision.h"
#include <stdint.h>

#ifndef PROGRAM_BYTES
#error "The exact OSDIPR1 extent must be supplied by the verified input"
#endif
_Static_assert(PROGRAM_BYTES >= sizeof(CSOsdiPrecisionProgramHeader), "Incomplete header");
_Static_assert(PROGRAM_BYTES <= UINT64_C(2147483648), "Export limit");

extern const uint8_t program_start[] __asm("section$start$__TEXT$__osdipr1");

__attribute__((visibility("default"))) const uint32_t OSDI_PRECISION_V1_COUNT = 1;
__attribute__((visibility("default"))) const CSOsdiPrecisionExportV1 OSDI_PRECISION_V1[] = {
    {1, sizeof(CSOsdiPrecisionExportV1), 0, 0, PROGRAM_BYTES, program_start}
};
