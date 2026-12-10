/* SPDX-License-Identifier: GPL-2.0 OR BSD-2-Clause */
/*
 * The upstream LZ4 calls the kernel API is built on, as lz4u_rename.h names
 * them. Streams are passed as void *: the kernel's LZ4_stream_t and friends
 * are the same size as upstream's, which lz4_core.c checks.
 */
#ifndef __LZ4U_API_H__
#define __LZ4U_API_H__

int lz4u_compress_fast_extState(void *state, const char *src, char *dst,
				int srcSize, int dstCapacity, int acceleration);
int lz4u_compress_destSize_extState(void *state, const char *src, char *dst,
				    int *srcSizePtr, int targetDstSize,
				    int acceleration);
void *lz4u_initStream(void *buffer, size_t size);
int lz4u_loadDict(void *stream, const char *dictionary, int dictSize);
int lz4u_saveDict(void *stream, char *safeBuffer, int maxDictSize);
int lz4u_compress_fast_continue(void *stream, const char *src, char *dst,
				int srcSize, int dstCapacity, int acceleration);

int lz4u_decompress_safe(const char *src, char *dst, int compressedSize,
			 int dstCapacity);
int lz4u_decompress_safe_partial(const char *src, char *dst, int compressedSize,
				 int targetOutputSize, int dstCapacity);
int lz4u_decompress_fast(const char *src, char *dst, int originalSize);
int lz4u_setStreamDecode(void *stream, const char *dictionary, int dictSize);
int lz4u_decompress_safe_continue(void *stream, const char *src, char *dst,
				  int srcSize, int dstCapacity);
int lz4u_decompress_fast_continue(void *stream, const char *src, char *dst,
				  int originalSize);
int lz4u_decompress_safe_usingDict(const char *src, char *dst, int srcSize,
				   int dstCapacity, const char *dictStart,
				   int dictSize);
int lz4u_decompress_fast_usingDict(const char *src, char *dst, int originalSize,
				   const char *dictStart, int dictSize);

#endif
