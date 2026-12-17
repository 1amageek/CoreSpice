#include <libproc.h>
#include <stddef.h>
#include <sys/proc.h>
_Static_assert(PROC_PGRP_ONLY == 2 && PROC_PIDTASKINFO == 4, "Unexpected task selection");
_Static_assert(sizeof(pid_t) == 4 && sizeof(struct proc_taskinfo) == 96, "Unexpected task size");
_Static_assert(offsetof(struct proc_taskinfo, pti_resident_size) == 8, "Unexpected resident size field");
int main(void) { return 0; }
