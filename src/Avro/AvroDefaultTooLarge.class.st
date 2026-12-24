"
I am signalled when the defaults of a schema have more values than AvroDefaultEncoder writes. A short text can ask for this: records whose fields are records with two defaults each, many times over.

```
[ AvroDefaultTooLarge signal: 'the defaults of the schema have more than 1000000 values' ]
	on: AvroError
	do: [ :error | error messageText ]
```
"
Class {
	#name : 'AvroDefaultTooLarge',
	#superclass : 'AvroError',
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}
