# Your own classes

A record is read as an `AvroRecord`. An `AvroMapper` reads and writes objects of your
classes in its place.

```smalltalk
schema := AvroSchema fromString: '{"type":"record","name":"Pair","fields":[
	{"name":"left","type":"int"},
	{"name":"right","type":"string"}]}'.
mapper := AvroMapper on: schema.
(mapper mapClass: Association to: 'Pair')
	at: 'left' get: #key set: #key:;
	at: 'right' get: #value set: #value:.

bytes := mapper encode: 1 -> 'one'.
mapper decode: bytes. "=> 1->'one'"
```

`mapClass:` takes the record that has the name of the class. `mapClass:to:` names it.

## How a field is found

What you do not say, the mapper finds by the name of the field. For the field `first_name`
it looks for the messages `first_name` and `first_name:`, then for a variable with this
name, and then for the same with `firstName`. A field that is not found is an
`AvroMappingError` that says what to do. It is also an error when two fields would have
the same message, because one value would replace the other.

`at:get:set:` takes selectors or blocks. The first block has the object, the second one
has the object and the value.

## Objects that do not change

`createWith:` makes the object from an `AvroRecord`. No field is set after that.

```smalltalk
places := AvroSchema fromString: '{"type":"record","name":"Place","fields":[
	{"name":"x","type":"int"},
	{"name":"y","type":"int"}]}'.
mapper := AvroMapper on: places.
(mapper mapClass: Point to: 'Place') createWith: [ :record | (record at: 'x') @ (record at: 'y') ].
mapper decode: (mapper encode: 3 @ 4). "=> (3@4)"
```

## Files and other schemas

Give the mapper to the reader or to the writer of a file:

```smalltalk
file := FileSystem memory / 'places.avro'.
file avroWrite: places do: [ :writer |
	writer mapper: mapper.
	writer nextPut: 3 @ 4 ].
file avroReadDo: [ :reader |
	reader mapper: mapper.
	reader next ]. "=> (3@4)"
```

A writer refuses a mapper whose schema has other types or other logical types than the
file. Its documentation can be different.

`decode:writtenWith:` reads bytes of another schema. For a file, also send
`readerSchema:` with the schema of the mapper.

## Make the classes

`makeClassesIn:prefix:` makes a class with accessors for each record that has no mapping
yet:

```
mapper := AvroMapper on: schema.
mapper makeClassesIn: 'Shop-Records' prefix: 'Shop'.
```

A class that is there already is not changed. A field whose name is an important message
or a word of the language, such as `class` or `self`, gets the accessor `classValue` or
`selfValue`.
