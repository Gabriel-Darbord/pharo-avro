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

{ #category : 'resolving' }
AvroBytesSchema >> promote: aString [

	^ aString utf8Encoded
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

{ #category : 'messages' }
AvroBytesSchema >> startFrame: aMessage with: aDecoder [
	"All that comes after the header is the value."

	aDecoder on: (AvroEncoder new
			 writeBytes: (aMessage allButFirst: 5);
			 contents)
]

{ #category : 'messages' }
AvroBytesSchema >> withoutFrameLength: aByteArray [
	"Schema registries leave out the length when the value of a message is bytes and nothing else."

	^ (AvroDecoder on: aByteArray) readBytes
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
