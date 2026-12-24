"
My values are ByteArrays. I refuse a String: the user has to say how a text becomes bytes.

```
(AvroSchema fromString: '""bytes""') encode: 'é' utf8Encoded
```
"
Class {
	#name : 'AvroBytesSchema',
	#superclass : 'AvroPrimitiveSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'converting' }
AvroBytesSchema class >> bytesFromJson: aJsonValue in: anEncoder [
	"In JSON each byte is a character, from 0 to 255."

	(aJsonValue isString and: [ aJsonValue allSatisfy: [ :each | each asInteger < 256 ] ]) ifFalse: [
		^ anEncoder fail: aJsonValue isNot: 'a string of characters from 0 to 255' ].
	^ aJsonValue asByteArray
]

{ #category : 'accessing' }
AvroBytesSchema class >> typeName [
	^ 'bytes'
]

{ #category : 'testing' }
AvroBytesSchema >> accepts: aValue [

	^ aValue isKindOf: ByteArray
]

{ #category : 'resolving' }
AvroBytesSchema >> isPromotedTo: aReaderSchema [

	^ aReaderSchema typeName = 'string'
]

{ #category : 'reading' }
AvroBytesSchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroBytesSchema >> plainRankOf: aValue in: anEncoder [

	^ (self accepts: aValue)
		  ifTrue: [ 4 ]
		  ifFalse: [ 0 ]
]

{ #category : 'reading' }
AvroBytesSchema >> readJsonFrom: aDecoder [

	^ aDecoder readBytes asString
]

{ #category : 'reading' }
AvroBytesSchema >> readPlainFrom: aDecoder [

	^ aDecoder readBytes
]

{ #category : 'reading' }
AvroBytesSchema >> skipIn: aDecoder [

	aDecoder skipBytes: (aDecoder readSizeOf: 'the bytes')
]

{ #category : 'writing' }
AvroBytesSchema >> writeJson: aJsonValue on: anEncoder [

	anEncoder writeBytes: (self class bytesFromJson: aJsonValue in: anEncoder)
]

{ #category : 'writing' }
AvroBytesSchema >> writePlain: aValue on: anEncoder [

	(self accepts: aValue) ifFalse: [ ^ anEncoder fail: aValue isNot: 'a ByteArray' ].
	anEncoder writeBytes: aValue
]
