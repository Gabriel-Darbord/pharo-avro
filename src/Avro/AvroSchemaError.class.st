"
I am signalled for a text that is JSON but not a schema. My place is the path in the JSON text, for example '/fields/2/type'.

```
[ AvroSchema fromString: '{""type"":""array"",""items"":""integer""}' ]
	on: AvroSchemaError
	do: [ :error | error place ]
```
"
Class {
	#name : 'AvroSchemaError',
	#superclass : 'AvroError',
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}
