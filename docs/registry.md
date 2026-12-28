# Schema registries

A program that sends Avro through Kafka usually writes only the number of the schema in
each message. The schema is in a *registry*, a server that all the programs know.
`AvroSchemaRegistry` is a client for it. It speaks the REST interface of Confluent's
[Schema Registry](https://docs.confluent.io/platform/current/schema-registry/develop/api.html),
which other registries have too.

Load the group `Registry`. It loads the connections with TLS of
[pharo-http2](https://github.com/Gabriel-Darbord/pharo-http2), which call the C library
OpenSSL. Without `https`, OpenSSL is not needed.

```smalltalk
Metacello new
	baseline: 'Avro';
	repository: 'github://Gabriel-Darbord/pharo-avro:main/src';
	load: 'Registry'.
```

## Read and write messages

A registry keeps the versions of a schema under a name, the *subject*. By custom, the
values of the topic `orders` have the subject `orders-value`, and its keys `orders-key`.

```smalltalk
registry := AvroSchemaRegistry on: 'http://localhost:8081'.
schema := AvroSchema fromString: '{"type":"record","name":"Order","fields":[
	{"name":"item","type":"string"},
	{"name":"price","type":"int"}]}'.

orders := registry subject: 'orders-value'.
message := orders encode: { 'item' -> 'book'. 'price' -> 7 } asDictionary as: schema.
registry decode: message. "=> Order(item: 'book' price: 7)"
```

There are three ways to write:

| Message | Which schema |
| --- | --- |
| `encode:as:` | The one that you give. The first time, it is registered under the subject. |
| `encode:mapper:` | The one of the mapper, for [objects of your classes](objects.md). It is registered too. |
| `encode:` | The latest version of the subject. Nothing is registered. |

In many teams, a program must not register a schema. Send `registersSchemas: false` to the
registry. Then `encode:as:` and `encode:mapper:` only look for the schema, and signal an
`AvroRegistryError` when the subject does not have it.

And three ways to read:

| Message | What it answers |
| --- | --- |
| `decode:` | The value as it was written. |
| `decode:as:` | The value in the form of your own schema, whatever version the message has. |
| `decode:mapper:` | An object of your classes. |

```smalltalk
own := AvroSchema fromString: '{"type":"record","name":"Order","fields":[
	{"name":"item","type":"string"},
	{"name":"price","type":"double"},
	{"name":"currency","type":"string","default":"EUR"}]}'.
registry decode: message as: own. "=> Order(item: 'book' price: 7.0 currency: 'EUR')"
```

[pharo-kafka-client](https://github.com/Gabriel-Darbord/pharo-kafka-client/blob/main/docs/avro.md)
shows the whole way, from an object through a topic to an object.

## What is asked, and when

The client asks for a schema once, and keeps it as long as you keep the client: a number
always means the same schema. When many processes need the same schema at the same time,
one of them asks and the others wait for its answer. So make one `AvroSchemaRegistry` for
the program, and use it in all its processes.

The latest version can change. `encode:` asks for it once and does not see a newer one.
`forgetSubjects` makes the client ask again.

A version keeps its schema, with one exception: when somebody deletes a subject for ever, a
new subject with the same name begins with version 1 again. Send `forgetSubjects` then too.
Without it, the client can read new messages with the old type of a reference.

An error is not kept. The next message that needs the schema makes a new request.

## Schemas and versions

```smalltalk
registered := orders register: own.
registered version. "=> 2"
orders versions. "=> #(1 2)"
(orders at: 1) schema = schema. "=> true"
(registry schemaAt: registered id) = own. "=> true"
```

`register:` answers an `AvroRegisteredSchema`, with the `id` that the messages name. A
schema that the subject has already gets no new version. `latest` answers the newest one,
and `find:` looks for a schema, and answers `nil` when the subject does not have it.

A registry refuses a schema that does not fit the version before it. What fits depends on
the *compatibility level*. Ask before you register:

```smalltalk
orders compatibilityLevel. "=> 'BACKWARD'"
orders isCompatible: (AvroSchema fromString: '"int"'). "=> false"
```

The registry compares the schema with the versions that the level names. For `BACKWARD` this
is the latest one, and for `BACKWARD_TRANSITIVE` all of them.

`incompatibilitiesOf:` answers the reasons of the registry. `compatibilityLevel:` changes
the level of a subject, and the same message to the registry changes it for all the
subjects that have none. [Schemas that change](schema-changes.md) says how to compare two
schemas without a registry.

## References

A schema can use a type that is registered under another subject. Give the registered
type when you register the schema:

```smalltalk
parser := AvroSchemaParser new.
customer := parser parseString: '{"type":"record","name":"shop.Customer","fields":[
	{"name":"name","type":"string"}]}'.
invoice := parser parseString: '{"type":"record","name":"shop.Invoice","fields":[
	{"name":"customer","type":"shop.Customer"}]}'.

known := (registry subject: 'customer') register: customer.
bill := (registry subject: 'invoices-value') register: invoice references: { known }.
message := bill encode: { 'customer' -> { 'name' -> 'Ada' } asDictionary } asDictionary.
registry decode: message. "=> Invoice(customer: Customer(name: 'Ada'))"
```

A parser knows the types that it has read before, so the second text can use the name of
the first. The registry gets a schema that only has this name. A reader gets the other
schema by itself, also when a reference leads to further ones.

The type in your schema must have the same fields in the same order as the one in the
registry. If not, you get an `AvroRegistryError`, because others would read wrong values.

The schema can also use a type that is inside the other one, such as an address in the
customer. Confluent's registry then writes this inner type out again in the text that it
keeps. This client reads such a text, but Confluent's client for Python refuses it. When
Python programs read your messages, register the inner type under a subject of its own, and
give it as a reference to both schemas.

`encode:as:` does not know the references of a schema that nobody registered in this
program: it would register the whole text. Register the schema with its references first,
as above.

## Passwords and TLS

```smalltalk
registry user: 'ana' password: 'secret'.
registry token: [ 'a new token' ].
registry headerAt: 'X-Team' put: 'orders'.
```

`user:password:` is for basic authentication, and `token:` for a bearer token. The last
one that you send counts. A block is evaluated for each request, because a token can end.
Take an address with `https`: with `http`, everybody on the network can read them.

With `https`, the certificate of the registry must come from an authority that OpenSSL
trusts, and must have the right name. For an authority of your own, give the file with
its certificate, in the form PEM:

```smalltalk
registry tlsSettings certificateAuthoritiesFile: '/etc/ssl/our-authority.pem'.
```

`tlsSettings` also takes the certificate that you show, when the registry asks for one.

## When something is wrong

| Error | When |
| --- | --- |
| `AvroRegistryUnavailableError` | The registry is down, too slow, or refuses for now; or its certificate is refused. Try again later. |
| `AvroRegistryError` | The registry refuses the request. `statusCode` is the one of HTTP, and `errorCode` the reason that the registry gives. The class above is a subclass. |
| `AvroUnknownSchemaError` | The registry has no schema with the number of a message. |

A request ends after the time that `timeout:` says, the connection included. The client
does not repeat a request by itself: you know better how long a message can wait.

```smalltalk
registry timeout: 5 seconds.
[ (registry subject: 'nobody') latest ]
	on: AvroRegistryError
	do: [ :error | error errorCode ]. "=> 40401"
```

## What it does not do

- It knows only schemas of Avro. A registry can also have JSON Schema and Protobuf: these
  are an `AvroRegistryError`.
- It reads the number of a schema from the first bytes of a message. New clients of
  Confluent can also write a longer identifier in a header of the record. This is not
  read.
- It has no rules of data contracts, such as the encryption of fields.
- It uses one address, no proxy, and does not follow a redirection.

[Comparison](comparison.md#registries) says with which registries it is checked.
