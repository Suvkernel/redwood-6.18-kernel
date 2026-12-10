// SPDX-License-Identifier: GPL-2.0 OR BSD-2-Clause
/* The kernel's LZ4 compression API, on upstream LZ4 (lz4_core.c) */
#include <linux/lz4.h>
#include <linux/module.h>
#include "lz4u_api.h"

int LZ4_compress_fast(const char *source, char *dest, int inputSize,
		      int maxOutputSize, int acceleration, void *wrkmem)
{
	return lz4u_compress_fast_extState(wrkmem, source, dest, inputSize,
					   maxOutputSize, acceleration);
}
EXPORT_SYMBOL(LZ4_compress_fast);

int LZ4_compress_default(const char *source, char *dest, int inputSize,
			 int maxOutputSize, void *wrkmem)
{
	return LZ4_compress_fast(source, dest, inputSize, maxOutputSize,
				 LZ4_ACCELERATION_DEFAULT, wrkmem);
}
EXPORT_SYMBOL(LZ4_compress_default);

int LZ4_compress_destSize(const char *source, char *dest, int *sourceSizePtr,
			  int targetDestSize, void *wrkmem)
{
	return lz4u_compress_destSize_extState(wrkmem, source, dest,
					       sourceSizePtr, targetDestSize,
					       LZ4_ACCELERATION_DEFAULT);
}
EXPORT_SYMBOL(LZ4_compress_destSize);

void LZ4_resetStream(LZ4_stream_t *LZ4_stream)
{
	lz4u_initStream(LZ4_stream, sizeof(*LZ4_stream));
}

int LZ4_loadDict(LZ4_stream_t *LZ4_dict, const char *dictionary, int dictSize)
{
	return lz4u_loadDict(LZ4_dict, dictionary, dictSize);
}
EXPORT_SYMBOL(LZ4_loadDict);

int LZ4_saveDict(LZ4_stream_t *LZ4_dict, char *safeBuffer, int dictSize)
{
	return lz4u_saveDict(LZ4_dict, safeBuffer, dictSize);
}
EXPORT_SYMBOL(LZ4_saveDict);

int LZ4_compress_fast_continue(LZ4_stream_t *LZ4_stream, const char *source,
			       char *dest, int inputSize, int maxOutputSize,
			       int acceleration)
{
	return lz4u_compress_fast_continue(LZ4_stream, source, dest, inputSize,
					   maxOutputSize, acceleration);
}
EXPORT_SYMBOL(LZ4_compress_fast_continue);

MODULE_LICENSE("Dual BSD/GPL");
MODULE_DESCRIPTION("LZ4 compressor");
