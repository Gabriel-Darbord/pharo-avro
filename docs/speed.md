# Speed and memory

## Measure it

`python/speed.py` makes files with orders of eight fields, and says how long `fastavro`
needs to write and to read them. [Comparison with Python](comparison.md) says how to
install it.

```bash
venv/bin/python python/speed.py /tmp/avro-speed --count 1000000
```

Load the group `Comparison` in Pharo. It reads the same files, and writes the same records:

```
(AvroBenchmark on: '/tmp/avro-speed') run.
(AvroBenchmark on: '/tmp/avro-speed') runLargeFileOf: 1024.
```

The second line writes a file of 1024 megabytes and reads it again. It says how much more
memory the image needed. This stays near the size of some blocks, whatever the size of
the file.

Reading is as quick as with `fastavro` or quicker, packed or not, and so is writing
without a codec. Writing with `deflate` takes about twice as long as with `fastavro`.

`fastavro` makes Python dictionaries, and Pharo makes `AvroRecord`s. An `AvroRecord` holds
only its values, because the names of the fields are in the schema. This is a reason why
reading is quick here. `fastavro` packs with a C library, and Pharo packs with its own
code.

## What costs time

- **Packing.** Writing with `deflate` takes most of its time for packing. `null` is much
  quicker, and `zstandard` calls a C library.
- **Dictionaries.** `asDictionary` makes a new object for each record. Send `at:` to the
  record.
- **Making a schema.** Keep the `AvroSchema`. Do not parse its text for each value.
- **Comparing two schemas.** `decode:writtenWith:` compares them each time. Keep the
  answer of `readerOf:` for many values. A file reader and an `AvroSchemaStore` do this
  for you.
- **Logical types.** A DateAndTime takes longer to make than an Integer. When you need only
  a few of them, read with `withoutLogicalTypes`.
