# Comparison with Python

The specification of Avro is a text, and programs understand it differently. So this
library is checked against data and programs of others.

## What is compared

| With | What | Where |
| --- | --- | --- |
| the shared data of Apache Avro | canonical forms and fingerprints, files, schemas, a message, inputs that must be refused | in the unit tests, from `data/` |
| the tests of the Python package `avro` | each call in its tests for schemas, for data and for compatibility | in the unit tests, from `data/python/cases.json` |
| the Python packages `avro` and `fastavro` | random schemas with random values, and random pairs of schemas | `python/random_comparison.py` |
| the Python package `fastavro` | files that are packed with `snappy`, `bzip2` and `xz` | `python/exchange_files.py` |
| Confluent's client for Python, two registries and Kafka | messages with nested records, unions, logical types, references and a changed schema | `registry/` |

Cases of the Python tests that differ on purpose are in `data/python/exceptions.json`, each
with its reason. The test also fails when such a case begins to agree, so that the list
stays true.

Some of the Python tests give no case. They are in `data/python/silent.json`, each with
its reason.

## Random schemas

A script makes schemas and values, and writes them with both packages. Pharo reads what
they wrote, and writes the same values. Then the script reads the bytes of Pharo with both
packages.

```bash
python3 -m venv venv
venv/bin/pip install --require-hashes -r python/requirements.txt
venv/bin/python python/random_comparison.py make /tmp/avro-comparison --count 20000 --seed 1
```

Start Pharo with the variable `AVRO_COMPARISON=/tmp/avro-comparison`, load the group
`Comparison`, and run the tests of the package `Avro-Comparison`. Then:

```bash
venv/bin/python python/random_comparison.py check /tmp/avro-comparison
```

The script compares:

- the canonical form and the fingerprint of each schema;
- each value as single data, in a file, and in the JSON form;
- for each pair of schemas, whether the second can read the first, and the value it reads.

It counts the results, and ends with an error when Pharo differs from a package without a
known reason.

## Packed files

Another script writes files with `fastavro` in the codecs `snappy`, `bzip2` and `xz`. Pharo
reads them, and writes the same records with the same codec. Then `fastavro` reads the
files of Pharo.

```bash
venv/bin/python python/exchange_files.py make /tmp/avro-files
```

Start Pharo with the variable `AVRO_FILES=/tmp/avro-files`, load the group
`Compression-Tests`, and run the tests of the package `Avro-Compression-Tests`. Then:

```bash
venv/bin/python python/exchange_files.py check /tmp/avro-files
```

## Registries

The checks with real registries start Kafka and the registries in Docker. Confluent's
client for Python writes orders to a topic, and Pharo reads them. Then Pharo writes the
same orders, and the client for Python reads them. The orders have nested records, unions,
logical types and references, and the schema changes between two messages.

| Registry | How it is reached |
| --- | --- |
| Confluent's Schema Registry | without TLS |
| [Karapace](https://www.karapace.io) | with TLS, an authority of its own, and a password |

The checks also stop each registry while Pharo asks it, and let Pharo ask again when it is
back. Start Docker, load the group `Registry-Checks`, and run the tests of the package
`Avro-Registry-Checks`. The scripts of the containers are in `registry/`.

The two registries do not always answer the same. For example, Karapace does not say which
version a new schema has, so the client asks for it when somebody needs it.

## Where the packages differ

The packages do not always agree with each other. Then the specification decides. Each
known difference has a rule and a name in the script.

`avro`:

- knows no `aliases`, and no `default` of an enum, when it reads with another schema;
- does not read `bytes` as `string`, and does not read a `string` as `bytes`;
- takes the `string` or the `bytes` of a union for a value of the same type, also when the
  other one comes first. The specification asks for the first branch that fits;
- converts no numbers in arrays and maps, and does not look into a union when it compares
  two types;
- sometimes says that it can read every value, and then refuses one.

`fastavro`:

- fails with a `TypeError` for some pairs of schemas;
- does not compare the sizes of a `fixed` that is used a second time;
- crashes, or does not end, when it writes the JSON form of a schema that contains
  itself. The script does not ask it for that.

Both packages also write some files that they cannot read again. The script tells them
apart, and does not count them against Pharo.

## Damaged files

A test changes, adds and removes bytes in good files. Each damaged file has to give a value
or an `AvroError`, in a short time and with little memory. The number of files is in the
variable `AVRO_DAMAGED_FILES`. The test always makes the same files.
