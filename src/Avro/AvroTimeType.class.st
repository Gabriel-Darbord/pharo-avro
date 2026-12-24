"
I am a time of the day. My unit is the number of nanoseconds of one step: a million for time-millis, a thousand for time-micros. What is smaller than one step is cut off when I write.

```
| schema |
schema := AvroSchema fromString: '{""type"":""int"",""logicalType"":""time-millis""}'.
schema decode: (schema encode: (Time hour: 12 minute: 30 second: 0))
```
"
Class {
	#name : 'AvroTimeType',
	#superclass : 'AvroLogicalType',
	#instVars : [
		'unit'
	],
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'instance creation' }
AvroTimeType class >> named: aString for: aSchema [

	(aString = 'time-millis' and: [ aSchema typeName = 'int' ]) ifTrue: [ ^ self new setUnit: 1000000 ].
	^ (aString = 'time-micros' and: [ aSchema typeName = 'long' ]) ifTrue: [ self new setUnit: 1000 ]
]

{ #category : 'accessing' }
AvroTimeType class >> names [

	^ #( 'time-millis' 'time-micros' )
]

{ #category : 'testing' }
AvroTimeType >> accepts: aValue [

	^ aValue isKindOf: Time
]

{ #category : 'testing' }
AvroTimeType >> hasSameUnitAs: aLogicalType [

	^ (super hasSameUnitAs: aLogicalType) and: [ unit = aLogicalType unit ]
]

{ #category : 'converting' }
AvroTimeType >> plainValueFor: aValue in: anEncoder [

	^ (self accepts: aValue)
		  ifTrue: [ aValue asNanoSeconds // unit ]
		  ifFalse: [ aValue ]
]

{ #category : 'initialization' }
AvroTimeType >> setUnit: anInteger [

	unit := anInteger
]

{ #category : 'accessing' }
AvroTimeType >> unit [
	"The nanoseconds of one step."

	^ unit
]

{ #category : 'converting' }
AvroTimeType >> valueFor: anInteger in: aDecoder [

	| nanoSeconds |
	nanoSeconds := anInteger * unit.
	(nanoSeconds between: 0 and: 86399999999999) ifFalse: [ ^ aDecoder fail: ('{1} is no time of the day' format: { anInteger }) ].
	^ Time seconds: nanoSeconds // 1000000000 nanoSeconds: nanoSeconds \\ 1000000000
]
