# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

# epub - the zip container, packed by core `archive`.
#
# The `mimetype` entry has to come first and be stored with no extra field;
# `archive.pack` keeps the order and writes a `stored` entry that way.
# Entries are stored unless the book asks for compression: deflate makes a
# smaller file, but its output may change with the toolchain that runs it,
# and a stored archive is the same bytes on every interpreter.

# Every entry carries the same date, so two builds of the same book are the
# same file: 1980-01-01 00:00 UTC, the earliest a DOS timestamp can say.
def const ZIP_EPOCH as int init 315532800;

# One file on its way into the archive.
def struct File {
    name as string,
    data as bytes
};

# zipOf packs the files in the order given; `mimetype` being first is the
# caller's business. The first entry is always stored. With `deflate` set,
# every other entry is deflated where that makes it smaller (a JPEG stays
# stored).
func zipOf(files as list of File, deflate as bool) {
    def entries as list of archive.Entry;
    for (def i in 0..len($files)) {
        def stored as bool init true;
        if ($deflate and $i > 0) {
            $stored = len(compress.pack("deflate", $files[$i].data)) >= len($files[$i].data);
        }
        $entries[] = archive.Entry{
            name: $files[$i].name,
            data: $files[$i].data,
            mtime: ZIP_EPOCH,
            stored: $stored
        };
    }
    return archive.pack("zip", $entries);
}
