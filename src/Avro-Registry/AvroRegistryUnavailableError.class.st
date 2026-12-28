"
I say that a schema registry cannot answer now: there is no connection to it, its certificate is refused, it takes too long, or it says itself that it cannot work or has too many requests.

Nothing is remembered of it, so the same request can be sent again later.

```
[ (AvroSchemaRegistry on: 'http://localhost:1') schemaAt: 1 ]
	on: AvroRegistryUnavailableError
	do: [ :error | error messageText ]
```
"
Class {
	#name : 'AvroRegistryUnavailableError',
	#superclass : 'AvroRegistryError',
	#category : 'Avro-Registry-Errors',
	#package : 'Avro-Registry',
	#tag : 'Errors'
}
