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

{ #category : 'resolving' }
AvroPrimitiveSchema >> matches: aWriterSchema [

	^ (self class = aWriterSchema class or: [ aWriterSchema isPromotedTo: self ]) and: [
		  (self logicalConflictWith: aWriterSchema) isNil ]
]

{ #category : 'resolving' }
AvroPrimitiveSchema >> resolve: aWriterSchema with: aResolver [

	^ aResolver resolvePrimitive: aWriterSchema for: self
]

{ #category : 'resolving' }
AvroPrimitiveSchema >> schemaToReadAs: aReaderSchema [
	"Answer a schema that takes my bytes and answers a value for the reader, whose type matches mine. Most types have the same bytes as the larger one, which then reads them itself."

	^ aReaderSchema
]
