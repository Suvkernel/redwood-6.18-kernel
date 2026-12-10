// SPDX-License-Identifier: GPL-2.0 OR BSD-2-Clause
/*
 * LZ4 v1.11.1 (https://github.com/lz4/lz4, upstream/ is unmodified), built
 * for the kernel. Its fast decode loop decodes zram-sized pages about 12%
 * faster than the 1.8.3 code it replaces on the Cortex-A78 big cores and 4%
 * on the A55 little ones; encoding speed and ratio are the same.
 */
/* Kernel headers first: lz4u.h then clears the macros upstream redefines */
#include <linux/build_bug.h>
#include <linux/export.h>
#include <linux/module.h>
#include "lz4u.h"
#include "upstream/lz4.c"

/* The kernel's types in <linux/lz4.h> are passed straight to upstream */
static_assert(sizeof(LZ4_stream_t) == 16416, "LZ4_STREAMSIZE in <linux/lz4.h>");
static_assert(sizeof(LZ4_streamDecode_t) == 32, "LZ4_STREAMDECODESIZE in <linux/lz4.h>");

EXPORT_SYMBOL(LZ4_compressBound);
EXPORT_SYMBOL(LZ4_compress_fast_extState);
EXPORT_SYMBOL(LZ4_compress_destSize_extState);
EXPORT_SYMBOL(LZ4_initStream);
EXPORT_SYMBOL(LZ4_loadDict);
EXPORT_SYMBOL(LZ4_saveDict);
EXPORT_SYMBOL(LZ4_compress_fast_continue);
EXPORT_SYMBOL(LZ4_decompress_safe);
EXPORT_SYMBOL(LZ4_decompress_safe_partial);
EXPORT_SYMBOL(LZ4_decompress_fast);
EXPORT_SYMBOL(LZ4_setStreamDecode);
EXPORT_SYMBOL(LZ4_decompress_safe_continue);
EXPORT_SYMBOL(LZ4_decompress_fast_continue);
EXPORT_SYMBOL(LZ4_decompress_safe_usingDict);
EXPORT_SYMBOL(LZ4_decompress_fast_usingDict);

MODULE_LICENSE("Dual BSD/GPL");
MODULE_DESCRIPTION("LZ4 v1.11.1");
