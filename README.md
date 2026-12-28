# Avro for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-avro/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-avro/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Read and write [Apache Avro](https://avro.apache.org), a compact binary format
for records.

An Avro file begins with its *schema*: the names and the types of the fields. So
the records need no field names, and a program can read a file that it has never
seen. When the fields change over time, a program with the new schema still reads
the old files.

The library is written in Pharo only, and needs no other library. Optional groups
load one: for more codecs, and for schema registries.

## Install

Load the project in Pharo 13, 14 or 15:

```smalltalk
Metacello new
	baseline: 'Avro';
	repository: 'github://Gabriel-Darbord/pharo-avro:main/src';
	load.
```

## Example

This example writes a file and reads it again. It uses a file in memory. For a
file on the disk, take `'users.avro' asFileReference`.

```smalltalk
schema := AvroSchema fromString: '{"type":"record","name":"User","fields":[
	{"name":"name","type":"string"},
	{"name":"age","type":["null","int"]}]}'.

file := FileSystem memory / 'users.avro'.
file avroWrite: schema do: [ :writer |
	writer nextPut: { 'name' -> 'Ada'. 'age' -> 36 } asDictionary.
	writer nextPut: { 'name' -> 'Grace'. 'age' -> nil } asDictionary ].

file avroRecordsDo: [ :each | Transcript show: (each at: 'name'); cr ].
```

One value can also become bytes, without a file:

```smalltalk
bytes := schema encode: { 'name' -> 'Ada'. 'age' -> 36 } asDictionary. "=> #[6 65 100 97 2 72]"
schema decode: bytes. "=> User(name: 'Ada' age: 36)"
```

Inspect a schema or an `.avro` file to see its fields and its records.

## What it does

- Reads and writes every type of Avro 1.12, with all its logical types: dates,
  times, decimals, UUIDs.
- Reads and writes files of any size, one block at a time. The codecs are `null` and
  `deflate`. Optional groups add `zstandard`, `snappy`, `bzip2` and `xz`.
- Reads data that was written with another version of the schema, and says why two
  schemas do not fit.
- Reads and writes objects of your own classes, or makes the classes for a schema.
- Reads and writes the JSON form, and messages that only name their schema, as in
  Kafka. An optional group asks a schema registry for these schemas.
- Refuses damaged data with an error that names the place. A file from a stranger
  cannot take all the memory.

## What it does not do

- It has no client for Kafka. It makes and reads the messages, and
  [pharo-kafka-client](https://github.com/Gabriel-Darbord/pharo-kafka-client) carries
  them.
- It does not know protocols, calls between programs (RPC), and the schema language
  IDL.
- It does not compare values by the sort order of Avro.

Avro is not the best format for everything.
[When to use it](docs/when-to-use.md) compares it with JSON, CSV and Parquet.

## Documentation

- [Schemas and values](docs/schemas.md): which Pharo object each type is, logical
  types, unions, the JSON form.
- [Files](docs/files.md): reading, writing, adding records, codecs, large files,
  limits.
- [Schemas that change](docs/schema-changes.md): what a new schema can read, and
  what it does with it.
- [Your own classes](docs/objects.md): objects in place of records.
- [Messages](docs/messages.md): single values for Kafka and other queues.
- [Schema registries](docs/registry.md): the schemas of the messages, versions,
  passwords, errors.
- [When to use it](docs/when-to-use.md): Avro, JSON, CSV or Parquet.
- [Comparison with Python](docs/comparison.md): how the results are checked, and
  where the Python packages differ.
- [Speed and memory](docs/speed.md): what costs time, and how to measure it.
- [Development](docs/development.md): the packages, the tests and the scripts.
- [Changelog](CHANGELOG.md)

## Licence

This project has the [MIT](LICENSE) licence. The test data in `data/` comes from
Apache Avro and has the [Apache License 2.0](data/LICENSE.txt).
[data/README.md](data/README.md) says where each file comes from. Loading the
library does not load this data.
