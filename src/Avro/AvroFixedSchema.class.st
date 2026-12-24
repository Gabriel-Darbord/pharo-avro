"
My values are ByteArrays that all have my size.

```
(AvroSchema fromString: '{""type"":""fixed"",""name"":""Pair"",""size"":2}') encode: #[ 1 2 ]
```
"
Class {
	#name : 'AvroFixedSchema',
	#superclass : 'AvroNamedSchema',
	#instVars : [
		'size'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroFixedSchema class >> typeName [
	^ 'fixed'
]

{ #category : 'testing' }
AvroFixedSchema >> accepts: aValue [

	^ (aValue isKindOf: ByteArray) and: [ aValue size = size ]
]

{ #category : 'converting' }
AvroFixedSchema >> jsonWith: aPrinter [
	^ aPrinter jsonOfFixed: self
]

{ #category : 'resolving' }
AvroFixedSchema >> matches: aWriterSchema [

	^ (super matches: aWriterSchema) and: [ size = aWriterSchema size and: [ (self logicalConflictWith: aWriterSchema) isNil ] ]
]

{ #category : 'reading' }
AvroFixedSchema >> minimumSize [

	^ size
]

{ #category : 'writing' }
AvroFixedSchema >> plainRankOf: aValue in: anEncoder [

	^ (self accepts: aValue)
		  ifTrue: [ 4 ]
		  ifFalse: [ 0 ]
]

{ #category : 'reading' }
AvroFixedSchema >> readJsonFrom: aDecoder [

	^ (aDecoder readFixed: size) asString
]

{ #category : 'reading' }
AvroFixedSchema >> readPlainFrom: aDecoder [

	^ aDecoder readFixed: size
]

{ #category : 'resolving' }
AvroFixedSchema >> resolve: aWriterSchema with: aResolver [

	^ aResolver resolveFixed: aWriterSchema for: self
]

{ #category : 'accessing' }
AvroFixedSchema >> size [
	"The number of bytes of each value."

	^ size
]

{ #category : 'accessing' }
AvroFixedSchema >> size: anInteger [

	size := anInteger
]

{ #category : 'reading' }
AvroFixedSchema >> skipIn: aDecoder [

	aDecoder skipBytes: size
]

{ #category : 'writing' }
AvroFixedSchema >> writeJson: aJsonValue on: anEncoder [

	self writePlain: (AvroBytesSchema bytesFromJson: aJsonValue in: anEncoder) on: anEncoder
]

{ #category : 'writing' }
AvroFixedSchema >> writePlain: aValue on: anEncoder [

	(self accepts: aValue) ifFalse: [ ^ anEncoder fail: aValue isNot: ('a ByteArray of size {1}' format: { size }) ].
	anEncoder writeFixed: aValue
]
