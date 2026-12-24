"
My values are Strings, written in UTF-8. I refuse a ByteArray, and bytes that are not valid UTF-8.

```
(AvroSchema fromString: '""string""') encode: 'élan'
```
"
Class {
	#name : 'AvroStringSchema',
	#superclass : 'AvroPrimitiveSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroStringSchema class >> typeName [
	^ 'string'
]

{ #category : 'resolving' }
AvroStringSchema >> isPromotedTo: aReaderSchema [

	^ aReaderSchema typeName = 'bytes'
]

{ #category : 'reading' }
AvroStringSchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroStringSchema >> plainRankOf: aValue in: anEncoder [

	aValue isString ifFalse: [ ^ 0 ].
	^ aValue isSymbol
		  ifTrue: [ 3 ]
		  ifFalse: [ 4 ]
]

{ #category : 'reading' }
AvroStringSchema >> readPlainFrom: aDecoder [

	^ aDecoder readString
]

{ #category : 'resolving' }
AvroStringSchema >> schemaToReadAs: aReaderSchema [
	"Bytes come from a text that I read first, because it has to be UTF-8."

	^ self class = aReaderSchema class
		  ifTrue: [ aReaderSchema ]
		  ifFalse: [ self promotedTo: aReaderSchema ]
]

{ #category : 'reading' }
AvroStringSchema >> skipIn: aDecoder [

	aDecoder skipBytes: (aDecoder readSizeOf: 'the string')
]

{ #category : 'writing' }
AvroStringSchema >> writePlain: aValue on: anEncoder [

	aValue isString ifFalse: [ ^ anEncoder fail: aValue isNot: 'a String' ].
	anEncoder writeString: aValue
]
