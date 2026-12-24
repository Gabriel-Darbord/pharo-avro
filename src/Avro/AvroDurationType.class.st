"
I am an AvroDuration, as three numbers of 32 bits without a sign: months, days and milliseconds.

```
| schema |
schema := AvroSchema fromString: '{""type"":""fixed"",""name"":""Span"",""size"":12,""logicalType"":""duration""}'.
schema encode: (AvroDuration months: 1 days: 2 milliseconds: 3)
```
"
Class {
	#name : 'AvroDurationType',
	#superclass : 'AvroLogicalType',
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'instance creation' }
AvroDurationType class >> named: aString for: aSchema [

	^ (aSchema typeName = 'fixed' and: [ aSchema size = 12 ]) ifTrue: [ self new ]
]

{ #category : 'accessing' }
AvroDurationType class >> names [

	^ #( 'duration' )
]

{ #category : 'testing' }
AvroDurationType >> accepts: aValue [

	^ aValue isKindOf: AvroDuration
]

{ #category : 'converting' }
AvroDurationType >> plainValueFor: aValue in: anEncoder [

	| bytes |
	(self accepts: aValue) ifFalse: [ ^ aValue ].
	bytes := ByteArray new: 12.
	{
		aValue months.
		aValue days.
		aValue milliseconds } withIndexDo: [ :number :index |
			(number isInteger and: [ number between: 0 and: 16rFFFFFFFF ]) ifFalse: [
				^ anEncoder fail: aValue isNot: 'a duration of three positive numbers with 32 bits' ].
			bytes uint32AtOffset: index - 1 * 4 put: number ].
	^ bytes
]

{ #category : 'converting' }
AvroDurationType >> valueFor: aByteArray in: aDecoder [

	^ AvroDuration
		  months: (aByteArray uint32AtOffset: 0)
		  days: (aByteArray uint32AtOffset: 4)
		  milliseconds: (aByteArray uint32AtOffset: 8)
]
