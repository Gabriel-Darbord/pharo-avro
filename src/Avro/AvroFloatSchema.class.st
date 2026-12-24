"
My values are floating point numbers of 32 bits. Pharo has no such numbers, so I round a Float when I write it, and refuse one that is too large.

```
| schema |
schema := AvroSchema fromString: '""float""'.
schema decode: (schema encode: 0.1)
```
"
Class {
	#name : 'AvroFloatSchema',
	#superclass : 'AvroPrimitiveSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroFloatSchema class >> typeName [
	^ 'float'
]

{ #category : 'resolving' }
AvroFloatSchema >> isPromotedTo: aReaderSchema [

	^ aReaderSchema typeName = 'double'
]

{ #category : 'reading' }
AvroFloatSchema >> minimumSize [

	^ 4
]

{ #category : 'writing' }
AvroFloatSchema >> plainRankOf: aValue in: anEncoder [

	^ aValue isFloat
		  ifTrue: [ 3 ]
		  ifFalse: [
				  aValue isNumber
					  ifTrue: [ 1 ]
					  ifFalse: [ 0 ] ]
]

{ #category : 'resolving' }
AvroFloatSchema >> promote: anInteger [

	^ AvroDoubleSchema floatFrom: anInteger
]

{ #category : 'reading' }
AvroFloatSchema >> readPlainFrom: aDecoder [

	^ aDecoder readFloat
]

{ #category : 'resolving' }
AvroFloatSchema >> schemaToReadAs: aReaderSchema [
	"My four bytes become a Float too."

	^ self class = aReaderSchema class
		  ifTrue: [ aReaderSchema ]
		  ifFalse: [ self ]
]

{ #category : 'reading' }
AvroFloatSchema >> skipIn: aDecoder [

	aDecoder skipBytes: 4
]

{ #category : 'writing' }
AvroFloatSchema >> writeJson: aJsonValue on: anEncoder [

	self writePlain: (AvroDoubleSchema floatFromJson: aJsonValue) on: anEncoder
]

{ #category : 'writing' }
AvroFloatSchema >> writePlain: aValue on: anEncoder [
	"The encoder refuses a Float that is too large. A larger number of another class has no Float at all."

	| float |
	aValue isNumber ifFalse: [ ^ anEncoder fail: aValue isNot: 'a number' ].
	float := AvroDoubleSchema floatFrom: aValue.
	(float isInfinite and: [ aValue isFloat not ]) ifTrue: [ ^ anEncoder fail: aValue isNot: 'a number of 32 bits' ].
	anEncoder writeFloat: float
]
