"
I am a date without a time zone, as the number of days since 1 January 1970.

A Date of Pharo begins at midnight with the offset of the image. I answer it as Date year:month:day: does, so that the two are equal.

```
| schema |
schema := AvroSchema fromString: '{""type"":""int"",""logicalType"":""date""}'.
schema encode: (Date year: 1970 month: 1 day: 2)
```
"
Class {
	#name : 'AvroDateType',
	#superclass : 'AvroLogicalType',
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'accessing' }
AvroDateType class >> dayOfEpoch [
	"The Julian day number of 1 January 1970."

	^ 2440588
]

{ #category : 'instance creation' }
AvroDateType class >> named: aString for: aSchema [

	^ aSchema typeName = 'int' ifTrue: [ self new ]
]

{ #category : 'accessing' }
AvroDateType class >> names [

	^ #( 'date' )
]

{ #category : 'testing' }
AvroDateType >> accepts: aValue [

	^ aValue isKindOf: Date
]

{ #category : 'converting' }
AvroDateType >> plainValueFor: aValue in: anEncoder [

	^ (self accepts: aValue)
		  ifTrue: [ aValue julianDayNumber - self class dayOfEpoch ]
		  ifFalse: [ aValue ]
]

{ #category : 'converting' }
AvroDateType >> valueFor: anInteger in: aDecoder [

	^ Date julianDayNumber: anInteger + self class dayOfEpoch offset: DateAndTime localOffset
]
