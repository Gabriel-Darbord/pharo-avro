"
I say that a message names a schema that the AvroSchemaStore does not have. My key is what the message says: a ByteArray with the eight bytes of a fingerprint, or the number that a registry gave to the schema.

```
[ AvroSchemaStore new decode: (ByteArray streamContents: [ :out | out nextPutAll: #[ 195 1 ]; next: 8 put: 0 ]) ]
	on: AvroUnknownSchemaError
	do: [ :error | error key ]
```
"
Class {
	#name : 'AvroUnknownSchemaError',
	#superclass : 'AvroDecodeError',
	#instVars : [
		'key'
	],
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}

{ #category : 'accessing' }
AvroUnknownSchemaError >> key [

	^ key
]

{ #category : 'accessing' }
AvroUnknownSchemaError >> key: aByteArrayOrInteger [

	key := aByteArrayOrInteger
]
