# When to use Avro

| You want | Take |
| --- | --- |
| many records of the same form, written one after the other and read as a whole | **Avro** |
| data whose fields change over the years | **Avro**, because each file has its schema and there are rules for changes |
| messages between programs in different languages, with a fixed form | **Avro**, or another format with a schema |
| a text that people read and change, or a web service | **JSON** |
| a few values, or values that all have another form | **JSON**: a schema costs more than it brings |
| a table for a spreadsheet | **CSV** |
| questions about a few columns of a very large table | **Parquet** |

## JSON

JSON is easy to read and every language has it. It writes the names of the fields again
in each record, it has no dates, no bytes and no exact decimals, and nothing says which
fields there must be. For many records Avro is smaller, and quicker to read.

Pharo reads JSON with `STONJSON`, which is in every image, and with NeoJSON.

## CSV

CSV is a text with a table, without types. It has no lists and no records inside records.
Each program has its own rules for commas, quotes and empty places. Take it when a person
opens the file in a spreadsheet.

## Parquet

Avro stores record after record. Parquet stores column after column. This changes what is
quick:

- To compute the sum of one column out of fifty, Parquet reads one column. Avro reads
  everything.
- Values of one column look alike, so Parquet files are often smaller.
- To write records as they arrive, or to read whole records, Avro is simpler. It writes a
  block of records and is done.

For Parquet and for column tables in memory, use one of these projects:

- [PharoArrow](https://github.com/Evref-BL/PharoArrow) calls the C libraries of Apache
  Arrow, for tables in memory and for Parquet files.
- [MooseParquet](https://github.com/moosetechnology/MooseParquet) saves Moose models as
  Parquet files, with PharoArrow.

Both need C libraries on the computer. Avro for Pharo needs none.
