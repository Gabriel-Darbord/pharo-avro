"
I say that a class and a record of a schema do not go together: a field that the class has no message and no variable for, for example.

```
| mapper |
mapper := AvroMapper on: (AvroSchema fromString: '{""type"":""record"",""name"":""Pair"",""fields"":[{""name"":""left"",""type"":""int""}]}').
mapper mapClass: Point to: 'Pair'.
[ mapper encode: 1 @ 2 ]
	on: AvroMappingError
	do: [ :error | error messageText ]
```
"
Class {
	#name : 'AvroMappingError',
	#superclass : 'AvroError',
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}
