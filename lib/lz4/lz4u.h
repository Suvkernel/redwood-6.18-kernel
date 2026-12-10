/* SPDX-License-Identifier: GPL-2.0 OR BSD-2-Clause */
/*
 * Settings for building upstream/lz4.c inside the kernel. Included by
 * lz4_core.c only: the kernel API
 * in <linux/lz4.h> uses the same names, so the two never meet in one file.
 */
#ifndef __LZ4U_H__
#define __LZ4U_H__

/*
 * Kernel macros that upstream LZ4 spells its own way: noinline would turn
 * its __attribute__((noinline)) into a nested attribute, and the rest it
 * defines again; current is a variable name there. Kernel headers are included before this file.
 */
#undef noinline
#undef current
#undef likely
#undef unlikely
#undef MIN
#undef MAX

/* No libc: no malloc, and the copies go to the compiler's builtins */
#define LZ4_FREESTANDING 1
#define LZ4_memcpy(dst, src, size) __builtin_memcpy(dst, src, size)
#define LZ4_memset(p, v, size) __builtin_memset(p, v, size)
#define LZ4_memmove(dst, src, size) __builtin_memmove(dst, src, size)

/* Free-standing upstream has no heap */
#define LZ4_HEAPMODE 0

/*
 * Copy 32 bytes at a time, not 64. With 64-byte copies (upstream's default
 * on arm64 since 1.11) the decoder writes up to 64 bytes past its position,
 * but LZ4_DECOMPRESS_INPLACE_MARGIN still allows for 32, and EROFS decodes
 * in place with that margin: on the phone 43 of 1155 blocks then failed to
 * decode. With 32-byte copies every block decoded, with 15 bytes of margin
 * to spare, and the fast loop keeps most of its speed (+12% vs +15%).
 */
#define LZ4_WILDCOPY64 0

/* Must match LZ4_MEMORY_USAGE in <linux/lz4.h>: it sizes LZ4_stream_t */
#define LZ4_MEMORY_USAGE 14

/* The kernel API maps onto the extState and dictionary calls */
#define LZ4_STATIC_LINKING_ONLY
#define LZ4_DISABLE_DEPRECATE_WARNINGS

#include "lz4u_rename.h"

#endif
