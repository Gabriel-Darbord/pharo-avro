"
I am signalled when bytes, or JSON data, are not a value of the schema that they are read with: they are too short, too long, damaged, or larger than a limit allows. My place is the path in the value.

```
[ (AvroSchema fromString: '""string""') decode: #[ 200 1 65 ] ]
	on: AvroDecodeError
	do: [ :error | error messageText ]
```
"
Class {
	#name : 'AvroDecodeError',
	#superclass : 'AvroError',
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}
