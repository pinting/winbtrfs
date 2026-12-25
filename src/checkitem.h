/* Copyright (c) Dénes Tornyi 2026
 *
 * This file is part of WinBtrfsFork.
 *
 * WinBtrfsFork is free software: you can redistribute it and/or modify
 * it under the terms of the GNU Lesser General Public Licence as published by
 * the Free Software Foundation, either version 3 of the Licence, or
 * (at your option) any later version.
 *
 * WinBtrfsFork is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Lesser General Public Licence for more details.
 *
 * You should have received a copy of the GNU Lesser General Public Licence
 * along with WinBtrfsFork.  If not, see <http://www.gnu.org/licenses/>. */

#pragma once

#include <stdint.h>
#include <stddef.h>
#include <assert.h>
#include "btrfs.h"

/* What the metadata from a disk has to be like before the driver works with it. Checksums only say that a block is
 * as somebody wrote it. These checks are about what the rest of the driver relies on: that lengths stay within the
 * item, that nothing is divided by zero, that addresses don't wrap around. They aren't a check of the file system.
 *
 * Nothing of Windows is used here, so that the same code can be tested and fuzzed on any computer. */

typedef struct {
    uint32_t nodesize;
    uint32_t sectorsize;
    uint32_t csum_size;
} check_params;

// Each returns NULL if all is well, otherwise what's wrong.
const char* check_superblock_values(const struct btrfs_super_block* sb);
const char* check_chunk(const struct btrfs_chunk* c, uint32_t size, uint64_t address, uint32_t sectorsize);
const char* check_item(const check_params* p, const struct btrfs_key* key, const uint8_t* data, uint32_t size);

/* A file's extent, before its data is read: the ranges in it are within the extent, and its sizes such that buffers can
 * be made of them. data has passed check_item. The extents of a file have to be checked in their order: *end (0 at the
 * first one) is where the one before ends. This is for whoever reads files, as only the file that's wrong should give
 * an error: check_item's errors make the other files in the same leaf unreadable, too. */
const char* check_file_extent(const check_params* p, uint64_t offset, const uint8_t* data, uint32_t size, uint64_t* end);

// buf is a whole node or leaf (nodesize bytes). *item is the number of the item that's wrong.
const char* check_tree_block(const check_params* p, const uint8_t* buf, uint32_t* item);
