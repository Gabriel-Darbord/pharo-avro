"
I am a moment, as the number of steps since 1970 began in UTC. My unit is the number of nanoseconds of one step. What is smaller than one step is cut off when I write.

I answer a DateAndTime in UTC: the bytes do not say which offset the writer had.

```
| schema |
schema := AvroSchema fromString: '{""type"":""long"",""logicalType"":""timestamp-micros""}'.
schema decode: (schema encode: DateAndTime now)
```
"
Class {
	#name : 'AvroTimestampType',
	#superclass : 'AvroLogicalType',
	#instVars : [
		'unit'
	],
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'instance creation' }
AvroTimestampType class >> named: aString for: aSchema [

	aSchema typeName = 'long' ifFalse: [ ^ nil ].
	^ self new setUnit: (self units detect: [ :each | aString endsWith: each key ]) value
]

{ #category : 'accessing' }
AvroTimestampType class >> names [

	^ self units collect: [ :each | self prefix , each key ]
]

{ #category : 'accessing' }
AvroTimestampType class >> prefix [

	^ 'timestamp-'
]

{ #category : 'accessing' }
AvroTimestampType class >> units [
	"The nanoseconds of one step, for the end of the name."

	^ {
		  ('millis' -> 1000000).
		  ('micros' -> 1000).
		  ('nanos' -> 1) }
]

{ #category : 'testing' }
AvroTimestampType >> accepts: aValue [

	^ aValue isKindOf: DateAndTime
]

{ #category : 'testing' }
AvroTimestampType >> hasSameUnitAs: aLogicalType [

	^ (super hasSameUnitAs: aLogicalType) and: [ unit = aLogicalType unit ]
]

{ #category : 'converting' }
AvroTimestampType >> plainValueFor: aValue in: anEncoder [

	^ (self accepts: aValue)
		  ifTrue: [ (self secondsOf: aValue) * (1000000000 // unit) + (aValue nanoSecond // unit) ]
		  ifFalse: [ aValue ]
]

{ #category : 'private' }
AvroTimestampType >> secondsOf: aDateAndTime [
	"Answer the seconds since 1970 began in UTC."

	^ aDateAndTime julianDayNumberUTC - AvroDateType dayOfEpoch * 86400 + aDateAndTime secondsSinceMidnightUTC
]

{ #category : 'initialization' }
AvroTimestampType >> setUnit: anInteger [

	unit := anInteger
]

{ #category : 'accessing' }
AvroTimestampType >> unit [
	"The nanoseconds of one step."

	^ unit
]

{ #category : 'converting' }
AvroTimestampType >> valueFor: anInteger in: aDecoder [

	| stepsOfDay day rest |
	stepsOfDay := 86400000000000 // unit.
	day := anInteger // stepsOfDay.
	rest := anInteger - (day * stepsOfDay) * unit.
	^ DateAndTime basicNew
		  setJdn: day + AvroDateType dayOfEpoch
		  seconds: rest // 1000000000
		  nano: rest \\ 1000000000
		  offset: Duration zero;
		  yourself
]
