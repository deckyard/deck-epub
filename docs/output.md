<!-- SPDX-License-Identifier: LGPL-3.0-only -->
<!-- SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev> -->

# What `build` writes

```text
mimetype                    stored, first: application/epub+zip
META-INF/container.xml      points at OEBPS/content.opf
OEBPS/content.opf           metadata, manifest, spine (version 3.0)
OEBPS/nav.xhtml             the table of contents
OEBPS/toc.ncx               when ncx is set
OEBPS/<chapters>            in reading order
OEBPS/<other files>         style.css, pictures, fonts
```

Every entry is stored by default: deflate's output can change with the
toolchain, and a stored archive is the same bytes on every interpreter. Set
`$b.compress = true` for a smaller file: every entry but `mimetype` is then
deflated (one that deflate does not shrink, such as a JPEG, stays stored).
The same interpreter build gives the same bytes; another build of Go's
compressor may give different ones, though always the same book. `read` sets
`compress` when a book has a deflated entry.

The navigation document also carries the landmarks (`<nav
epub:type="landmarks">`, hidden). A book's own, in `$b.landmarks`, are
written as they are; with none, they are generated from the book: `cover`
at the first chapter whose markup has an `epub:type` with `cover` (a page
wrapped in `<section epub:type="cover">`), and `bodymatter` at the first
linear chapter that is not that cover page. There is no generated `toc`
landmark: it would point at the navigation document, which is not in the
spine, and EPUBCheck refuses a landmark into a file outside it (RSC-011). For
the same reason a landmark or page whose target is not a chapter is left out
(`check` reports it). `$b.pages` becomes the navigation document's
`page-list`, the pages of a printed edition:

```jennifer
$b.landmarks = [epub.Landmark{type: "bodymatter", title: "Start", href: "text/one.xhtml"}];
$b.pages = [epub.PageTarget{label: "1", href: "text/one.xhtml#page1"}];
```

`read` returns generated landmarks as none, so a book with none reads back
with none and builds the same bytes again.

## Fixed layout

A comic or a picture book lays out each page itself. The rendition fields
say so for the whole book (`rendition:` metadata in the package), and a
chapter's `spineProperties` overrides them for one page or places it in a
spread:

```jennifer
def b as epub.Book init epub.book("Comic", "ja");
$b.direction = "rtl";
$b.layout = "pre-paginated";      # or "reflowable"
$b.orientation = "portrait";      # "auto", "landscape"
$b.spread = "landscape";          # "none", "portrait", "both", "auto"
$b.viewport = "width=1200, height=1600";
$b = epub.chapter($b, "p1.xhtml", "1", '<img src="img/p1.jpg" alt=""/>');
$b.chapters[0].spineProperties = "page-spread-left";
```

`flow` (`"paginated"`, `"scrolled-continuous"`, `"scrolled-doc"`,
`"auto"`) is the fourth field. A value out of its set is refused by `build`
(reason `"input"`); `""` writes nothing. `viewport` is the `<meta
name="viewport">` a fixed-layout page needs; like `direction`, a chapter
takes it when it is added, so set it first. `spineProperties` is written as
it is.

`check(b)` lists the links that lead nowhere, without refusing anything:
an `href`, `src` or `xlink:href` in a chapter, or a table of contents entry,
whose file is not in the book or whose `#fragment` is no `id` in the chapter
it points into. URLs with a scheme (`https:`, `mailto:`) are not followed.

```jennifer
for (def w in epub.check($b)) {
    io.eprintf("warning: %s\n", $w);
}
fs.writeBytes("notes.epub", epub.build($b));
```

`build` checks the whole book first and throws reason `"input"` for a book
without chapters, an href or manifest id used twice, a `date` that is not
a W3C date, a `modified` that is not `YYYY-MM-DDThh:mm:ssZ`, a `direction`
other than `""`, `"ltr"` and `"rtl"`, or a `cover` that is neither one of
its images nor a chapter.
Books built this way pass [EPUBCheck](https://www.w3.org/publishing/epubcheck/)
without errors or warnings.
