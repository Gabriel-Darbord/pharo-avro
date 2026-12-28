# Development

## Packages

| Package | Group | What it holds |
| --- | --- | --- |
| `Avro` | `Core` | the library, which needs only Pharo |
| `Avro-Inspector` | `Inspector`, the default | what the inspector shows of schemas, records and files |
| `Avro-Zstandard` | `Zstandard` | the codec `zstandard`, which needs `libzstd` |
| `Avro-Tests` | `Tests` | the unit tests |
| `Avro-Zstandard-Tests` | `Zstandard-Tests` | the tests of the codec `zstandard` |
| `Avro-Compression-Tests` | `Compression-Tests` | the tests of the codecs `snappy`, `bzip2` and `xz` |
| `Avro-Registry` | `Registry` | the client of a schema registry |
| `Avro-Registry-Tests` | `Registry-Tests` | its tests, with a small registry in the image |
| `Avro-Registry-Checks` | `Registry-Checks` | its checks with real registries, which need Docker |
| `Avro-Comparison` | `Comparison` | the comparison with Python, and the benchmark |

A good place to start reading is the class comment of `AvroSchema`. The tags of the package
`Avro` are its parts: `Schemas`, `JSON`, `Binary`, `Files`, `Codecs`, `Resolution` (reading
with another schema), `Logical types`, `Objects`, `Messages` and `Errors`.

## Tests

The tests read files from `data/`, so load them from a clone:

```
Metacello new
	baseline: 'Avro';
	repository: 'tonel:///path/to/pharo-avro/src';
	load: 'Tests'.
```

Then run the package `Avro-Tests`. It needs no network. It also runs the examples in the
class comments, in the README and in `docs/`: a block marked `smalltalk` runs, except one
that loads a project. A result in a comment such as `"=> 42"` is compared.

| Variable | What it does |
| --- | --- |
| `AVRO_DAMAGED_FILES` | the number of damaged files that the tests read; run 50000 after a change of a reader |
| `AVRO_COMPARISON` | the directory of [the comparison with Python](comparison.md); without it, this test is skipped |
| `AVRO_FILES` | the directory of [the files that Python packed](comparison.md#packed-files); without it, this test is skipped |

`python/test_schemas.py` tests the script that makes random schemas. It needs only Python.

## The test data

[data/README.md](../data/README.md) says where the data comes from. To make the cases of
the Python tests again, get the sources of `avro` 1.12.2 and run
`python/extract_cases.py`. Its first lines say how.

## Continuous integration

`ci.yml` runs the tests, the comparison and the checks with real registries on the Pharo
versions that are released.
`optional.yml` runs them on the development version of Pharo. That version can break for
reasons outside of this repository, so a failure there does not stop a merge.
