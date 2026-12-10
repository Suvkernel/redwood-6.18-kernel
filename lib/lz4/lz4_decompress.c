// SPDX-License-Identifier: GPL-2.0 OR BSD-2-Clause
/* The kernel's LZ4 decompression API, on upstream LZ4 (lz4_core.c) */
#ifdef STATIC
/*
 * Pre-boot decompressors (lib/decompress_unlz4.c) include this file whole.
 * arm64 has none; an architecture that does would need lz4_core.c too.
 */
#error "pre-boot LZ4 is not built for the upstream LZ4 port"
#endif

#include <linux/lz4.h>
#include <linux/module.h>
#include "lz4u_api.h"

int LZ4_decompress_safe(const char *source, char *dest, int compressedSize,
			int maxDecompressedSize)
{
	return lz4u_decompress_safe(source, dest, compressedSize,
				    maxDecompressedSize);
}
EXPORT_SYMBOL(LZ4_decompress_safe);

int LZ4_decompress_safe_partial(const char *src, char *dst, int compressedSize,
				int targetOutputSize, int dstCapacity)
{
	return lz4u_decompress_safe_partial(src, dst, compressedSize,
					    targetOutputSize, dstCapacity);
}
EXPORT_SYMBOL(LZ4_decompress_safe_partial);

int LZ4_decompress_fast(const char *source, char *dest, int originalSize)
{
	return lz4u_decompress_fast(source, dest, originalSize);
}
EXPORT_SYMBOL(LZ4_decompress_fast);

int LZ4_setStreamDecode(LZ4_streamDecode_t *LZ4_streamDecode,
			const char *dictionary, int dictSize)
{
	return lz4u_setStreamDecode(LZ4_streamDecode, dictionary, dictSize);
}
EXPORT_SYMBOL(LZ4_setStreamDecode);

int LZ4_decompress_safe_continue(LZ4_streamDecode_t *LZ4_streamDecode,
				 const char *source, char *dest,
				 int compressedSize, int maxOutputSize)
{
	return lz4u_decompress_safe_continue(LZ4_streamDecode, source, dest,
					     compressedSize, maxOutputSize);
}
EXPORT_SYMBOL(LZ4_decompress_safe_continue);

int LZ4_decompress_fast_continue(LZ4_streamDecode_t *LZ4_streamDecode,
				 const char *source, char *dest,
				 int originalSize)
{
	return lz4u_decompress_fast_continue(LZ4_streamDecode, source, dest,
					     originalSize);
}
EXPORT_SYMBOL(LZ4_decompress_fast_continue);

int LZ4_decompress_safe_usingDict(const char *source, char *dest,
				  int compressedSize, int maxOutputSize,
				  const char *dictStart, int dictSize)
{
	return lz4u_decompress_safe_usingDict(source, dest, compressedSize,
					      maxOutputSize, dictStart,
					      dictSize);
}
EXPORT_SYMBOL(LZ4_decompress_safe_usingDict);

int LZ4_decompress_fast_usingDict(const char *source, char *dest,
				  int originalSize, const char *dictStart,
				  int dictSize)
{
	return lz4u_decompress_fast_usingDict(source, dest, originalSize,
					      dictStart, dictSize);
}
EXPORT_SYMBOL(LZ4_decompress_fast_usingDict);

MODULE_LICENSE("Dual BSD/GPL");
MODULE_DESCRIPTION("LZ4 decompressor");
