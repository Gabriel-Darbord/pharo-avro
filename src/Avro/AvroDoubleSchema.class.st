"
My values are floating point numbers of 64 bits, which are the Floats of Pharo.

```
(AvroSchema fromString: '""double""') encode: 1 / 3
```
"
Class {
	#name : 'AvroDoubleSchema',
	#superclass : 'AvroPrimitiveSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'converting' }
AvroDoubleSchema class >> floatFrom: aNumber [
	"Answer the nearest Float. Pharo rounds some negative integers with more than 53 bits to the one next to it, and no positive one."

	^ (aNumber isInteger and: [ aNumber negative ])
		  ifTrue: [ aNumber negated asFloat negated ]
		  ifFalse: [ aNumber asFloat ]
]

{ #category : 'converting' }
AvroDoubleSchema class >> floatFromJson: aJsonValue [
	"JSON has no NaN and no infinities, so strings stand for them."

	aJsonValue = 'NaN' ifTrue: [ ^ Float nan ].
	aJsonValue = 'Infinity' ifTrue: [ ^ Float infinity ].
	^ aJsonValue = '-Infinity'
		  ifTrue: [ Float negativeInfinity ]
		  ifFalse: [ aJsonValue ]
]

{ #category : 'accessing' }
AvroDoubleSchema class >> typeName [
	^ 'double'
]

{ #category : 'reading' }
AvroDoubleSchema >> minimumSize [

	^ 8
]

{ #category : 'writing' }
AvroDoubleSchema >> plainRankOf: aValue in: anEncoder [

	^ aValue isFloat
		  ifTrue: [ 4 ]
		  ifFalse: [
				  aValue isNumber
					  ifTrue: [ 2 ]
					  ifFalse: [ 0 ] ]
]

{ #category : 'resolving' }
AvroDoubleSchema >> promote: anInteger [

	^ self class floatFrom: anInteger
]

{ #category : 'reading' }
AvroDoubleSchema >> readPlainFrom: aDecoder [

	^ aDecoder readDouble
]

{ #category : 'reading' }
AvroDoubleSchema >> skipIn: aDecoder [

	aDecoder skipBytes: 8
]

{ #category : 'writing' }
AvroDoubleSchema >> writeJson: aJsonValue on: anEncoder [

	self writePlain: (self class floatFromJson: aJsonValue) on: anEncoder
]

{ #category : 'writing' }
AvroDoubleSchema >> writePlain: aValue on: anEncoder [

	| float |
	aValue isNumber ifFalse: [ ^ anEncoder fail: aValue isNot: 'a number' ].
	float := self class floatFrom: aValue.
	(float isInfinite and: [ aValue isFloat not ]) ifTrue: [ ^ anEncoder fail: aValue isNot: 'a number of 64 bits' ].
	anEncoder writeDouble: float
]
