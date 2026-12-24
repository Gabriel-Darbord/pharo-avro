"
I am signalled when a value does not fit the schema that it is written with. My place is the path in the value, for example 'address.streets[3]'.

```
[ (AvroSchema fromString: '{""type"":""array"",""items"":""int""}') encode: #( 1 2 '3' ) ]
	on: AvroEncodeError
	do: [ :error | error place ]
```
"
Class {
	#name : 'AvroEncodeError',
	#superclass : 'AvroError',
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}
