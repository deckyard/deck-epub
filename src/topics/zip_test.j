# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

# epub - white-box tests for the zip container. The layout EPUB requires
# (a stored first entry with no extra field, the fixed date) is tested
# against fixed byte values, not against the code that made it. Spliced into
# epub_test.j via include.

# A 0x0201-byte entry: its sizes in the local header (offsets 18 and 22)
# come low byte first.
func testLittleEndianFieldsAreWrittenLowByteFirst() {
    def z as bytes init zipOf([File{name: "a", data: binary.make(0x0201)}], false);
    testing.assertEqual($z[18..22], encoding.fromText("hex", "01020000"));
    testing.assertEqual($z[22..26], encoding.fromText("hex", "01020000"));
    testing.assertEqual($z[26..28], encoding.fromText("hex", "0100"));
}

# Every entry is dated 1980-01-01 00:00 (DOS time 0, date 0x0021, at
# offsets 10 and 12), and a stored entry has no extra field (offset 28).
func testEveryEntryCarriesTheFixedDate() {
    def z as bytes init zipOf([File{name: "a", data: bytesOf("x")}], false);
    testing.assertEqual($z[10..14], encoding.fromText("hex", "00002100"));
    testing.assertEqual($z[28..30], encoding.fromText("hex", "0000"));
    def back as list of archive.Entry init archive.unpack("zip", $z);
    testing.assertEqual($back[0].mtime, ZIP_EPOCH);
}

# With `deflate`, the first entry stays stored, a text that shrinks is
# deflated and one that would not shrink stays stored.
func testDeflateSparesMimetypeAndWhatWouldNotShrink() {
    def z as bytes init zipOf(
        [
            File{name: "mimetype", data: bytesOf(MIMETYPE)},
            File{name: "long.txt", data: bytesOf(strings.replicate("a", 400))},
            File{name: "tiny", data: bytesOf("q")}
        ],
        true);
    def back as list of archive.Entry init archive.unpack("zip", $z);
    testing.assertTrue($back[0].stored);
    testing.assertFalse($back[1].stored);
    testing.assertTrue($back[2].stored);
    testing.assertEqual(textOf($back[1].data), strings.replicate("a", 400));
}

func testTheArchiveOpensWithAStoredMimetype() {
    def z as bytes init zipOf(
        [
            File{name: "mimetype", data: bytesOf(MIMETYPE)},
            File{name: "OEBPS/style.css", data: bytesOf(CSS)}
        ],
        false);
    testing.assertTrue(binary.startsWith($z, encoding.fromText("hex", "504b0304")));
    # Bytes 8 and 9 are the compression method: 0 is stored, 8 is deflate.
    testing.assertEqual($z[8], 0);
    testing.assertEqual($z[9], 0);
    testing.assertEqual(textOf($z[30..38]), "mimetype");
    testing.assertEqual(textOf($z[38..38 + len(MIMETYPE)]), MIMETYPE);
}

# Stored, not deflated, for every entry: a payload that would certainly
# compress is in the archive verbatim.
func testEntriesAreNotCompressed() {
    def payload as string init strings.replicate("a", 400);
    def z as bytes init zipOf([File{name: "long.txt", data: bytesOf($payload)}], false);
    testing.assertTrue(binary.contains($z, bytesOf($payload)));
}

func testTheDirectoryCountsEveryEntry() {
    def z as bytes init zipOf(
        [
            File{name: "a", data: bytesOf("1")},
            File{name: "b", data: bytesOf("2")},
            File{name: "c", data: bytesOf("3")}
        ],
        false);
    def end as int init len($z) - 22;
    testing.assertTrue(binary.startsWith($z[$end..len($z)], encoding.fromText("hex", "504b0506")));
    testing.assertEqual($z[$end + 10], 3);
}

# The archive is a zip other readers take: `archive.unpack` gets every entry
# back, in order and intact.
func testTheArchiveUnpacksWithTheArchiveLibrary() {
    def z as bytes init zipOf(
        [
            File{name: "mimetype", data: bytesOf(MIMETYPE)},
            File{name: "a/b.txt", data: bytesOf("hello")},
            File{name: "empty", data: bytesOf("")}
        ],
        false);
    def back as list of archive.Entry init archive.unpack("zip", $z);
    testing.assertEqual(len($back), 3);
    testing.assertEqual($back[0].name, "mimetype");
    testing.assertEqual($back[1].name, "a/b.txt");
    testing.assertEqual(textOf($back[1].data), "hello");
    testing.assertEqual(len($back[2].data), 0);
}
