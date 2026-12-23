# nutria-yaml

A source-aware YAML **prototype** written in Nutria, outside the interpreter. There are no runtime dependencies beyond stock Nutria. The first consumer is a workflow inspection experiment for Scharf; this is not a full YAML implementation or a replacement for Scharf’s policy scanner.

## Try it

From this checkout with Nutria v0.50.0 (the version used by CI):

~~~sh
brew install nutria-lang/brew/nutria
nutria --version
~~~

Or [download the v0.50.0 standalone binary](https://github.com/nutria-lang/nutriac/releases/tag/v0.50.0). Then run:

~~~sh
nutria --check smoke.nutria
nutria test smoke.nutria
nutria --allow-read=examples/workflow.yaml smoke.nutria examples/workflow.yaml
~~~

The smoke script prints each literal `uses:` value with its source range. It follows collection aliases explicitly, retaining their use locations, and stops on a cycle or traversal limit. An error never emits an empty success report.

To use the library in another project, copy the `yaml/` directory (including its license) from a pinned revision into `vendor/yaml/` under the entry program's directory. It then imports as `vendor/yaml`:

~~~nutria
import vendor/yaml

fun inspect(source: String) {
    let parsed = yaml.TryParse(source)
    if !parsed.ok {
        Println(parsed.code, parsed.span.line, parsed.span.column)
        return
    }
    let doc = parsed.document
    for entry := yaml.Entries(doc, yaml.Root(doc)) {
        let (key, value) = entry
        Println(yaml.Text(doc, key), yaml.Kind(doc, value))
    }
}
~~~

## Document API

- `TryParse(source)` returns a read-only outcome record: `ok`, `document`, `code`, and `span`. Stock Nutria does not expose constructors for custom `Result` values.
- `Root(doc)` returns a document-local integer node ID. `Kind`, `Text`, and `Span` inspect a node; `Entries` and `Items` return fresh lists in source order. Mapping entries are `(key, value)` pairs; duplicate keys are retained.
- `Kind(doc, id)` now returns `yaml.NodeKind`, not a string. Use `yaml.NodeKind.Mapping`, `Sequence`, `Scalar`, or `Alias` (qualified as `yaml.NodeKind.<Variant>`). An out-of-range ID returns `yaml.NodeKind.Invalid`.
- For a full walk, `NodeAt(doc, id)` returns a read-only node with `id`, `kind`, `value`, `span`, `target`, `first` (first child), and `next` (next sibling). Structural links are nodes or `null`; mapping keys and values alternate. Following a link needs no lookup or new list. Aliases have no child link.
- Aliases have their own span. `AliasTarget(doc, id)` returns the ID of the most recent preceding anchor with that name, or `-1` on a non-alias. The library never expands aliases. Callers must bound alias traversal and detect cycles.
- Spans use zero-based half-open UTF-8 byte offsets and one-based Unicode-code-point line and column coordinates. A leading UTF-8 BOM does not count as a visible column. Quoted scalars retain the quotes in their span; `Text` returns the decoded string. A value span excludes its anchor prefix. Scalars are never implicitly coerced into numbers, booleans, or null.

## Scope and limits

The prototype accepts one document, block mappings and sequences, single-line flow collections and quoted scalars, literal block scalars, comments, and document-local anchors and aliases. It intentionally rejects directives, custom tags, plain merge keys, complex keys, compact mapping pairs inside flow sequences, folded block scalars, explicit block-scalar indentation indicators, and bare CR line endings. It does not evaluate GitHub Actions expressions, load includes, write source, or perform I/O. Validate the supported subset against the consuming application before using it to gate CI.

The parser enforces 64 KiB input, 8,192 nodes, and 32 levels of nesting. Nutria's own execution budget still applies and can stop a run before those limits. The default budget handled all four tested Scharf workflows. A generated 1,000-step job needed about 5.44 million billed steps to parse or 5.58 million to parse and list references, so larger runs are not ready for default settings.

The package is Apache-2.0. See [LICENSE](LICENSE).
