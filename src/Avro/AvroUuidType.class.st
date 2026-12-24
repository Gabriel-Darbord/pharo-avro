"
I am a UUID, as a text of 36 characters or as 16 bytes.

```
| schema |
schema := AvroSchema fromString: '{""type"":""string"",""logicalType"":""uuid""}'.
schema decode: (schema encode: UUID new)
```
"
Class {
	#name : 'AvroUuidType',
	#superclass : 'AvroLogicalType',
	#instVars : [
		'isText'
	],
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'instance creation' }
AvroUuidType class >> named: aString for: aSchema [

	aSchema typeName = 'string' ifTrue: [ ^ self new setIsText: true ].
	^ (aSchema typeName = 'fixed' and: [ aSchema size = 16 ]) ifTrue: [ self new setIsText: false ]
]

{ #category : 'accessing' }
AvroUuidType class >> names [

	^ #( 'uuid' )
]

{ #category : 'testing' }
AvroUuidType >> accepts: aValue [

	^ aValue isKindOf: UUID
]

{ #category : 'private' }
AvroUuidType >> bytesFrom: aString [
	"Answer the sixteen bytes, or nil. Some writers leave the hyphens out."

	| digits bytes |
	digits := (aString size = 36 and: [ #( 9 14 19 24 ) allSatisfy: [ :index | (aString at: index) = $- ] ])
		          ifTrue: [ aString copyWithout: $- ]
		          ifFalse: [ aString ].
	digits size = 32 ifFalse: [ ^ nil ].
	bytes := ByteArray new: 16.
	1 to: 16 do: [ :index |
		| high low |
		high := (digits at: index * 2 - 1) digitValue.
		low := (digits at: index * 2) digitValue.
		((high between: 0 and: 15) and: [ low between: 0 and: 15 ]) ifFalse: [ ^ nil ].
		bytes at: index put: high * 16 + low ].
	^ bytes
]

{ #category : 'converting' }
AvroUuidType >> plainValueFor: aValue in: anEncoder [

	(self accepts: aValue) ifTrue: [
			^ isText
				  ifTrue: [ aValue printString ]
				  ifFalse: [ aValue uuidData ] ].
	(isText and: [ aValue isString and: [ (self bytesFrom: aValue) isNil ] ]) ifTrue: [ ^ anEncoder fail: aValue isNot: 'a UUID' ].
	^ aValue
]

{ #category : 'initialization' }
AvroUuidType >> setIsText: aBoolean [

	isText := aBoolean
]

{ #category : 'converting' }
AvroUuidType >> valueFor: aPlainValue in: aDecoder [

	| bytes |
	bytes := isText
		         ifTrue: [ self bytesFrom: aPlainValue ]
		         ifFalse: [ aPlainValue ].
	^ bytes
		  ifNil: [ aDecoder fail: ('{1} is no UUID' format: { (aPlainValue printString truncateWithElipsisTo: 60) }) ]
		  ifNotNil: [ UUID nilUUID uuidData: bytes ]
]
