<!-- SPDX-License-Identifier: LGPL-3.0-only -->
<!-- SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev> -->

# Errors

Every error the deck throws itself is an `epub.EpubError`: kind `"epub"`, a
`message`, and a `reason` to act on.

| `reason` | Thrown when |
|---|---|
| `"archive"` | the bytes are not a zip, or it holds an unsafe name (`../x`) or a name twice |
| `"container"` | the `mimetype` entry is missing or holds other content, or `META-INF/container.xml` (or `encryption.xml`) is missing or malformed |
| `"package"` | the package document is malformed or lacks a title, language, unique identifier, manifest or spine, has a spine item whose file is missing, or has an href matching several archive names when case is ignored |
| `"drm"` | the book is DRM-protected (Adobe™ ADEPT, Readium™ LCP, Apple™ FairPlay™, or any encryption other than font obfuscation) |
| `"content"` | a chapter is neither UTF-8, UTF-16 nor in an ISO-8859 or Windows charset it declares, or a body given to `chapter` is not well-formed XHTML |
| `"toc"` | a `toc.ncx` is malformed, or a table of contents given to `build` does not nest or points outside the chapters |
| `"missing"` | `resource` finds no file with that href |
| `"input"` | a builder or `build` is given something it cannot write (a blank title, a used href, a book without chapters) |

A reached cap is a plain `Error` of kind `"limit"`, as everywhere in
Jennifer. Test `kind` before reading `reason`:

```jennifer
try {
    def b as epub.Book init epub.read($data);
} catch (e) {
    if ($e.kind == "epub" and $e.reason == "drm") {
        io.printf("this book is DRM-protected\n");
    } elseif ($e.kind == "limit") {
        io.printf("this book is too large\n");
    }
}
```

A helper that receives a caught error takes `epub.EpubError`, not `Error`:
a parameter typed `Error` does not accept a struct of another type.
