# Files

An Avro file has a header with the schema, and then blocks of records. Each block can
be packed with a *codec*.

## Write and read

```smalltalk
schema := AvroSchema fromString: '{"type":"record","name":"Reading","fields":[
	{"name":"station","type":"string"},
	{"name":"celsius","type":"double"}]}'.
file := FileSystem memory / 'weather.avro'.

file avroWrite: schema do: [ :writer |
	writer codecName: 'deflate'.
	writer metadataAt: 'made.by' put: 'the example'.
	writer nextPut: { 'station' -> 'Brest'. 'celsius' -> 11.5 } asDictionary ].

file avroAppendDo: [ :writer |
	writer nextPut: { 'station' -> 'Lille'. 'celsius' -> 8.0 } asDictionary ].

file avroRecordsDo: [ :each | Transcript show: (each at: 'station'); cr ].
```

- `avroWrite:do:` makes a new file. **A file that is there already is replaced.**
- `avroAppendDo:` adds records at the end, with the schema and the codec of the file. A
  file that is cut off at its end is refused.
- `avroRecordsDo:` gives one record after the other.
- `avroReadDo:` gives the reader, which knows more:

```smalltalk
file avroReadDo: [ :reader | reader upToEnd size ]. "=> 2"
file avroReadDo: [ :reader | reader codecName ]. "=> 'deflate'"
file avroReadDo: [ :reader | reader metadataAt: 'made.by' ]. "=> 'the example'"
file avroReadDo: [ :reader | reader recordCount ]. "=> 2"
file avroReadDo: [ :reader | reader skip: 1. reader next at: 'station' ]. "=> 'Lille'"
```

`recordCount` and `skip:` do not unpack the blocks that they pass, so they are quick.

A record that does not fit the schema signals an `AvroEncodeError`. The file stays
good: the block of code can handle the error and write the next record.

The reader and the writer also work on any binary stream, with `AvroFileReader on:` and
`AvroFileWriter on:schema:`. Send `close` to a writer that you made yourself.

To read the records as those of another schema, send `readerSchema:` to the reader
first. [Schemas that change](schema-changes.md) says what is possible.

## Codecs

| Codec | |
| --- | --- |
| `null` | Not packed. |
| `deflate` | Written in Pharo, nothing to install. |
| `zstandard` | Load the group `Zstandard`. It loads [pharo-zstd](https://github.com/Gabriel-Darbord/pharo-zstd), which calls the C library `libzstd`. This library has to be on the computer. |
| `snappy`, `bzip2`, `xz` | Refused with an `AvroMissingCodecError`. No library for them is known that works in Pharo 13 or later. |

```smalltalk
Metacello new
	baseline: 'Avro';
	repository: 'github://Gabriel-Darbord/pharo-avro:main/src';
	load: 'Zstandard'.
```

Another program can write a file with `snappy` again with `deflate`. In Python, after
`pip install "fastavro[codecs]"`:

```python
import fastavro

with open("old.avro", "rb") as old, open("new.avro", "wb") as new:
    reader = fastavro.reader(old)
    fastavro.writer(new, reader.writer_schema, reader, codec="deflate")
```

A package can bring one more codec: a subclass of `AvroCodec` that says its `codecName`
is found by its name. `AvroZstandardCodec` is an example.

## Large files

The reader and the writer hold one block at a time, so a file can be larger than the
memory. `blockSize:` of the writer says how many bytes of records go in one block. Large
blocks are packed better, and small blocks need less memory.

A program can also read only a part of a file. Several images can share the work: give
each one a part, and every record is read exactly once.

```smalltalk
half := file size // 2.
file avroReadDo: [ :reader | reader recordsFrom: 0 to: half do: [ :each | each at: 'station' ] ].
file avroReadDo: [ :reader | reader recordsFrom: half to: file size do: [ :each | each at: 'station' ] ].
```

## Files from strangers

A damaged file signals an `AvroError`, and never another error:

- `AvroFileError`: the header or a block is wrong.
- `AvroDecodeError`: a value is wrong. Its `place` says which one.
- `AvroSchemaError`: the schema in the header is wrong.

No length in a file is believed before it is checked, so a small file cannot ask for a
large memory. These limits can be changed:

| Limit | Message | At first |
| --- | --- | --- |
| bytes of a block, packed or not | `maximumBlockSize:` of the reader | 64 megabytes |
| records, arrays and maps inside each other | `maximumDepth:` of its `decoder` | 10 000 |
| values that take no byte, such as `null`, in one record | `maximumFreeValues:` of its `decoder` | one million |

The defaults in a schema have a limit of their own, which is fixed: a million values, or
16 megabytes, for all fields together.

A block of 64 megabytes that is allowed can still hold millions of small values. When
the data comes from strangers and memory is short, choose a lower limit.

## In the inspector

Inspect a FileReference to an `.avro` file to see its records in a table, its schema as
a tree, and its metadata. Only the first records are read. When the file is damaged,
the inspector shows the records before the damage, and the error.
