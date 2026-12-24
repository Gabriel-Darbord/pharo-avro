# Schemas and values

A schema says what the bytes mean. It is a JSON text:

```smalltalk
schema := AvroSchema fromString: '{"type":"record","name":"User","namespace":"org.example","fields":[
	{"name":"name","type":"string"},
	{"name":"age","type":["null","int"],"default":null}]}'.
schema fullName. "=> 'org.example.User'"
(schema fields collect: [ :each | each name ]). "=> #('name' 'age')"
```

`AvroSchema fromFile:` reads a schema from an `.avsc` file. A text that is not a
valid schema signals an `AvroSchemaError`. Its `place` is the path to the wrong part:

```smalltalk
[ AvroSchema fromString: '{"type":"record","name":"User","fields":[{"name":"name","type":"strin"}]}' ]
	on: AvroSchemaError
	do: [ :error | error place ]. "=> '/fields/0/type'"
```

A schema does not change after it was made. Keep it, and use it many times.

## The types

| Avro | Pharo, when read | also accepted when written |
| --- | --- | --- |
| null | `nil` | |
| boolean | `true`, `false` | |
| int, long | Integer | |
| float, double | Float | Integer, Fraction, ScaledDecimal |
| bytes, fixed | ByteArray | |
| string | String | Symbol |
| enum | Symbol | String |
| array | Array | any other ordered collection, but no String and no ByteArray |
| map | Dictionary with String keys | Dictionary with Symbol keys |
| record | `AvroRecord` | Dictionary with the names of the fields, or [an object of yours](objects.md) |
| union | the value of its branch | `AvroBranch` |

A value that does not fit signals an `AvroEncodeError` with its place:

```smalltalk
[ schema encode: { 'name' -> 'Ada'. 'age' -> 'old' } asDictionary ]
	on: AvroEncodeError
	do: [ :error | error place ]. "=> 'age'"
```

- An `int` has 32 bits and a `long` has 64. A larger number is an error, and never
  loses digits.
- A `float` has 32 bits, so writing rounds a Float. A number that is too large for it
  is an error.
- A String is never taken for `bytes`: say how the text becomes bytes, for example
  with `utf8Encoded`.
- All fields of a record are needed when you write it. The `default` of a field is for
  reading only, as [Schemas that change](schema-changes.md) explains.

An `AvroRecord` understands `at:`, `at:put:`, `keysAndValuesDo:` and `asDictionary`.

## Unions

A union such as `["null","int"]` has several branches. When you write a value, the
library looks for the branch that fits it best: the number 5 is an `int` before it is a
`long`. When two branches fit equally, the library does not choose, and signals an
`AvroEncodeError`. Two records with the same fields are an example. Name the branch with
an `AvroBranch` to choose it yourself:

```smalltalk
numbers := AvroSchema fromString: '["int","long"]'.
numbers encode: 5. "=> #[0 10]"
numbers encode: (AvroBranch named: 'long' value: 5). "=> #[2 10]"
```

A reader answers the value without its branch. To see the branch, use a decoder that
keeps it:

```smalltalk
decoder := AvroDecoder on: #[ 2 10 ].
decoder keepsBranches: true.
(decoder decode: numbers) name. "=> 'long'"
```

## Logical types

A logical type gives a more precise meaning to a plain type. A schema has it in the
attribute `logicalType`.

| logicalType | on | Pharo |
| --- | --- | --- |
| decimal | bytes, fixed | ScaledDecimal; an Integer or a Fraction can be written too |
| big-decimal | bytes | ScaledDecimal, as above |
| uuid | string, fixed of 16 | UUID |
| date | int | Date |
| time-millis, time-micros | int, long | Time |
| timestamp-millis, timestamp-micros, timestamp-nanos | long | DateAndTime in UTC |
| local-timestamp-millis, local-timestamp-micros, local-timestamp-nanos | long | DateAndTime with the offset 0, whose date and time are what counts |
| duration | fixed of 12 | `AvroDuration` |

```smalltalk
price := AvroSchema fromString: '{"type":"bytes","logicalType":"decimal","precision":9,"scale":2}'.
price decode: (price encode: 19.99s2). "=> 19.99s2"
```

- The plain value can be written too: an Integer for a `date`, for example.
- A decimal that would lose digits is an error. A Float is refused, because it is not
  exact. A decimal with more than 420 bytes is refused too, when it is written and when
  it is read.
- A time that is more precise than its type is cut off.
- A logical type that is unknown, or that does not fit its type, is ignored, as the
  specification asks. The value is then the plain one.
- `withoutLogicalTypes` answers a schema that reads and writes plain values.

To add a logical type of your own, write a subclass of `AvroLogicalType`. Its class
comment says which messages it needs.

## Print and compare

- `jsonString` and `prettyJsonString` print the schema, with its other attributes.
- `canonicalForm` is the text with only what changes how bytes are read.
- `fingerprint`, `md5Fingerprint` and `sha256Fingerprint` are short numbers for this
  text. Two schemas with the same fingerprint read bytes in the same way.
- `hasSameCanonicalFormAs:` compares two schemas in this way.

## The JSON form

Avro also has a JSON form for values. In it, a value of a union says its branch:

```smalltalk
json := schema encodeJson: { 'name' -> 'Ada'. 'age' -> 36 } asDictionary.
schema decodeJson: json. "=> User(name: 'Ada' age: 36)"
```

The text is `{"name":"Ada","age":{"int":36}}`. `jsonFromBytes:` and `bytesFromJson:`
change one form into the other, without making a Pharo object for you to keep.
