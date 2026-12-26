# Rebuilding a book that was read

`build` also takes a `Book` from `read`: the chapters are written as they
were read, so read and build of a book this deck wrote gives the same bytes,
as long as its titles, authors and description have no leading, trailing or
repeated whitespace (`read` trims metadata and collapses table of contents
labels the way a reader displays them).
A book from elsewhere may hold what the builders never make. `writable(b)`
returns the book as `build` writes it, every conversion a line in its
`notes`; rebuild a read book with it:

```jennifer
def b as epub.Book init epub.writable(epub.read(fs.readBytes("old.epub")));
for (def n in $b.notes) {
    io.eprintf("note: %s\n", $n);
}
fs.writeBytes("new.epub", epub.build($b));
```

`build` applies the same conversions itself, all but the last one below,
without the notes:

- **An XHTML 1.1 chapter** (an EPUB 2 book's) is written as HTML5: the
  HTML5 doctype instead of the XHTML 1.1 one, and without the `<meta
  http-equiv>` (Content-Type, Content-Style-Type, Content-Script-Type) and
  the table `summary` HTML5 forbids. Entities its DTD declared (`&nbsp;`)
  become the characters they stand for. The text and the rest of the markup
  stay as they are.
- **A chapter that declares another charset** (in its XML declaration or a
  `<meta>`) declares UTF-8 instead, which is what `build` writes.
- **A navigation document in the spine** stays a chapter, with its content,
  but loses its `nav` property, since `build` writes its own. When it was
  named `nav.xhtml` (or `toc.ncx`, `content.opf`), it is written as
  `nav-old.xhtml` and the links to it are rewritten as `rename` does; an id
  `nav` (or `ncx`, `pub-id`) becomes `nav-old1`.
- **The book's own navigation document, linked from chapters** (an index
  pointing at its entries; `read` keeps it as a file then) becomes a chapter
  out of the reading order, renamed and its links rewritten the same way.
- **A table of contents heading with nothing under it** is left out by
  `writable` only; `build` refuses one, so a builder's mistake stays
  visible.
- **A picture in the spine** (a fixed-layout comic) is wrapped in a
  generated XHTML page beside it (`img/p1.jpg` gets `img/p1.xhtml`, id
  `<id>-page`) that shows it; the picture stays a resource, and table of
  contents entries, landmarks and pages that pointed at it point at the
  page. The page keeps the picture's `spineProperties` (its spread), and in
  a fixed-layout book carries a viewport of the picture's size, read from a
  PNG, GIF or JPEG header (else the book's `viewport`, else
  `width=1000, height=1414`).

A read book whose file names have spaces, or a character the writer refuses
([writing](writing.md)), is refused by `build`. `rename`
moves a chapter or file to a new name and rewrites what points at it: the
links in every chapter, the table of contents, the landmarks, the pages and
the cover (a chapter that changes directory has its own links rewritten
too):

```jennifer
for (def r in $b.resources) {
    if (strings.contains($r.href, " ")) {
        $b = epub.rename($b, $r.href, strings.replace($r.href, " ", "-"));
    }
}
for (def c in $b.chapters) {
    if (strings.contains($c.href, " ")) {
        $b = epub.rename($b, $c.href, strings.replace($c.href, " ", "-"));
    }
}
for (def w in epub.check($b)) {
    io.eprintf("warning: %s\n", $w);
}
```

References `rename` cannot see (a stylesheet's `url(...)`, a script) are
not rewritten. `check` reports every `href` / `src` in a chapter that no
longer resolves.

A read book whose `dc:date` is not a W3C date is refused by `build` until
the date is fixed or cleared (`$b.date = ""`).

`read` is unchanged by this: it is the `Book` going into `build` that is
converted, and `read(build(b)) == b` still holds for every book the builders
make; `writable` changes nothing in such a book.

Media overlays (a narrated book's SMIL files) pass through: each chapter's
`mediaOverlay` (the manifest id of its SMIL file), the SMIL and audio files
among the resources, and the package's `media:` metadata in `mediaMeta`
(`Meta{property, refines, value}`) are read and written back. The deck does
not author overlays, and `build` refuses a `mediaOverlay` that names no SMIL
file of the book.
