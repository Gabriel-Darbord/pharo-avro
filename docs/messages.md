# Messages

A file has its schema in its header. In a queue, each message would need its schema, and
the schema is often larger than the value. So a message only names it. There are two
forms:

| Form | Header | Write it with |
| --- | --- | --- |
| *single object* of the Avro specification | `C3 01` and the fingerprint of the schema, in 8 bytes | `encodeMessage:` |
| *frame* of schema registries, as used with Kafka | `00` and the number of the schema in the registry, in 4 bytes | `encodeFramed:id:` |

An `AvroSchemaStore` knows the schemas and reads both forms:

```smalltalk
schema := AvroSchema fromString: '{"type":"record","name":"User","fields":[
	{"name":"name","type":"string"}]}'.
user := { 'name' -> 'Ada' } asDictionary.

store := AvroSchemaStore new.
store add: schema.
store at: 42 put: schema.

store decode: (schema encodeMessage: user). "=> User(name: 'Ada')"
store decode: (schema encodeFramed: user id: 42). "=> User(name: 'Ada')"
```

When the whole schema is `bytes`, a frame has the bytes alone, without their length. The
registry of Confluent asks for this. All other values have the same bytes in both forms:

```smalltalk
bytes := AvroSchema fromString: '"bytes"'.
bytes encode: #[ 65 66 ]. "=> #[4 65 66]"
bytes encodeFramed: #[ 65 66 ] id: 42. "=> #[0 0 0 0 42 65 66]"
```

`decode:as:` gives the values the form of your own schema, whatever schema the message
has. `decode:mapper:` answers [objects of your classes](objects.md).

## With a registry

A registry is a server that has the schemas of the messages.
[Schema registries](registry.md) shows the client for it.

A store can also take its schemas from any other place. `ifAbsent:` says how to get a
schema that the store does not have. The block has the number, or the eight bytes of the
fingerprint. It answers the schema, or `nil`. The store keeps the answer.

```smalltalk
files := FileSystem memory root.
files / '7.avsc' writeStreamDo: [ :stream | stream nextPutAll: '"string"' ].

store ifAbsent: [ :key |
	| file |
	file := files / (key asString , '.avsc').
	file exists ifTrue: [ AvroSchema fromString: file contents ] ].
store decode: #[0 0 0 0 7 6 65 100 97]. "=> 'Ada'"
```

A schema that nobody knows signals an `AvroUnknownSchemaError`, and `key` says which one
is missing.

## With Kafka

The bytes of a message are the value of a Kafka record. Any client that sends and receives
bytes can carry them.
[pharo-kafka-client](https://github.com/Gabriel-Darbord/pharo-kafka-client) is one that is
written in Pharo. [Its page about Avro](https://github.com/Gabriel-Darbord/pharo-kafka-client/blob/main/docs/avro.md)
shows a producer and a consumer.
