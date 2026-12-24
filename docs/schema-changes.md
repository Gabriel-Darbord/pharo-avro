# Schemas that change

Data lives longer than programs. Avro reads data with two schemas: the one that wrote it,
and the one that the program has now. A file brings the first one.

```smalltalk
old := AvroSchema fromString: '{"type":"record","name":"User","fields":[
	{"name":"name","type":"string"},
	{"name":"age","type":"int"}]}'.
new := AvroSchema fromString: '{"type":"record","name":"User","fields":[
	{"name":"fullName","type":"string","aliases":["name"]},
	{"name":"age","type":["null","long"]},
	{"name":"city","type":"string","default":"unknown"}]}'.

bytes := old encode: { 'name' -> 'Ada'. 'age' -> 36 } asDictionary.
new decode: bytes writtenWith: old. "=> User(fullName: 'Ada' age: 36 city: 'unknown')"
```

For a file, give the new schema to the reader:

```smalltalk
file := FileSystem memory / 'users.avro'.
file avroWrite: old do: [ :writer | writer nextPut: { 'name' -> 'Ada'. 'age' -> 36 } asDictionary ].
file avroReadDo: [ :reader | reader readerSchema: new. reader next at: 'city' ]. "=> 'unknown'"
```

To read many single values, keep `new readerOf: old`. It compares the two schemas once,
and `decode:` then reads the bytes of the old one.

## Can it read it?

```smalltalk
new canRead: old. "=> true"
old canRead: new. "=> false"
(old incompatibilitiesWith: new) first place. "=> 'name'"
(old incompatibilitiesWith: new) first kind. "=> #missingDefault"
```

`canRead:` is true when every value of the other schema can be read.
`incompatibilitiesWith:` answers every reason why not, each with its place, its kind and
a sentence. Ask in a test of your program before you change a schema.

An incompatibility does not always stop a reader. When only some values cannot be read,
such as a symbol that the new enum does not have, the reader signals an
`AvroDecodeError` at such a value. When no value at all can be read, `readerOf:` signals
an `AvroResolutionError` at once.

## The rules

| Change | What the reader does |
| --- | --- |
| A field is new | It has its `default`. Without a default, the schemas do not fit. |
| A field is gone | It is skipped. |
| Fields have another order | They are found by their names. |
| A field or a type has another name | It is found when the new schema has the old name in `aliases`. |
| `int` becomes `long`, `float` or `double`; `long` becomes `float` or `double`; `float` becomes `double` | The number is converted. |
| `string` becomes `bytes`, or `bytes` becomes `string` | The bytes stay the same. Bytes that are no UTF-8 are an error. |
| An enum loses a symbol | The symbol becomes the `default` of the new enum, or is an error. |
| A type becomes a union with this type | The value is read with its branch. |
| A union becomes one of its types | Values of the other branches are an error. |

Some points that the specification leaves open, or that surprise:

- The names of types are compared without their namespace.
- When the new schema is a union, the first branch that fits is taken, in the order of
  the union. So write the narrow types first: `["int","double"]`, and not
  `["double","int"]`.
- This is also true for two types with the same name in two namespaces, such as `a.User`
  and `b.User`: a value of `b.User` is read as the first one of them. Give the types of a
  union different names when the schema will change.
- When both schemas are equal, every value keeps its branch.
- An `int` or a `long` that becomes a `float` is not rounded to 32 bits.
- The logical type of the new schema decides. When both have a time with another unit,
  such as `timestamp-millis` and `timestamp-micros`, the value is converted.
- Two decimals fit only when they have the same scale and precision.
