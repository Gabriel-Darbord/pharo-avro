# Changelog

## Unreleased

- Read schemas from JSON, print them, and compute their canonical form and their
  fingerprints. An error names the wrong place.
- Read and write values as bytes and in the JSON form.
- Read and write files with the codecs `null` and `deflate`, one block at a time. Add
  records to a file, and read a part of a file.
- Read and write files with the codec `zstandard`, in a package of its own.
- Read and write files with the codecs `snappy`, `bzip2` and `xz`. The group `Compression`
  loads them from pharo-compression.
- Read data that was written with another schema, and say why two schemas do not fit.
- Read and write the logical types of Avro 1.12 as dates, times, decimals, UUIDs and
  durations.
- Read and write objects of ordinary classes, and make classes for a schema.
- Read and write single objects with a fingerprint, and the frame of schema registries.
- Ask a schema registry for the schemas of messages, register schemas there, also with
  references, and ask whether a new version fits. The group `Registry` has this client.
- Show schemas, records and files in the inspector.
- Compare the results with the Python packages `avro` 1.12.2 and `fastavro` 1.14.0 on
  random schemas. Compare the messages with Confluent's client for Python, through two
  registries.
