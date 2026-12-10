# SPDX-License-Identifier: GPL-2.0-only
ccflags-y += -O3

# Upstream LZ4 (upstream/, v1.11.1) under the kernel API: lz4_core.o holds
# the code, lz4_compress.o and lz4_decompress.o are the kernel's calls on it.
# LZ4 HC stays the kernel's own: upstream HC keeps up to 256 KiB of state on
# the stack when it has no heap, and a kernel stack is 16 KiB.
CFLAGS_lz4_core.o += -I$(src)/compat

obj-$(CONFIG_LZ4_CORE) += lz4_core.o
obj-$(CONFIG_LZ4_COMPRESS) += lz4_compress.o
obj-$(CONFIG_LZ4HC_COMPRESS) += lz4hc_compress.o
obj-$(CONFIG_LZ4_DECOMPRESS) += lz4_decompress.o
