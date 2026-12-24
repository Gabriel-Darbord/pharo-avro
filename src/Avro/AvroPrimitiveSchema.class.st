"
I am the root of the types that contain no other type and have no name of their own.

```
(AvroSchema fromString: '""long""') encode: 300
```
"
Class {
	#name : 'AvroPrimitiveSchema',
	#superclass : 'AvroSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'converting' }
AvroPrimitiveSchema >> jsonWith: aPrinter [
	^ aPrinter jsonOfPrimitive: self
]
