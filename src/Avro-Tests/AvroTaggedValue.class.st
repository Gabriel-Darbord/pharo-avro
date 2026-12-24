"
I turn values into JSON that keeps their types, and back. python/values.py of the repository does the same, so that a value in Pharo can be compared with one in Python. Its comment has the list of the tags.

```
AvroTaggedValue tag: #[ 0 255 ]
```
"
Class {
	#name : 'AvroTaggedValue',
	#superclass : 'Object',
	#category : 'Avro-Tests-Resources',
	#package : 'Avro-Tests',
	#tag : 'Resources'
}

{ #category : 'private' }
AvroTaggedValue class >> bitsOf: aFloat [

	^ aFloat isNaN
		  ifTrue: [ 'nan' ]
		  ifFalse: [
				  | bytes |
				  bytes := ByteArray new: 8.
				  bytes float64AtOffset: 0 put: aFloat.
				  bytes reversed hex ]
]

{ #category : 'private' }
AvroTaggedValue class >> decimalFrom: aString [

	| parts scale |
	parts := aString substrings: '.'.
	scale := parts size = 2
		         ifTrue: [ parts second size ]
		         ifFalse: [ 0 ].
	^ ScaledDecimal newFromNumber: (aString copyWithout: $.) asInteger / (10 raisedTo: scale) scale: scale
]

{ #category : 'private' }
AvroTaggedValue class >> is: aString before: anotherString [
	"Python sorts by the numbers of the characters."

	1 to: (aString size min: anotherString size) do: [ :index |
			| one other |
			one := (aString at: index) asInteger.
			other := (anotherString at: index) asInteger.
			one = other ifFalse: [ ^ one < other ] ].
	^ aString size <= anotherString size
]

{ #category : 'converting' }
AvroTaggedValue class >> tag: aValue [

	(aValue isNil or: [ aValue isInteger or: [ aValue == true or: [ aValue == false ] ] ]) ifTrue: [ ^ aValue ].
	aValue isString ifTrue: [ ^ aValue asString ].
	aValue isFloat ifTrue: [ ^ self tag: 'float' with: (self bitsOf: aValue) ].
	(aValue isKindOf: ByteArray) ifTrue: [ ^ self tag: 'bytes' with: aValue hex ].
	(aValue isKindOf: AvroRecord) ifTrue: [ ^ self tagDictionary: aValue asDictionary ].
	aValue isDictionary ifTrue: [ ^ self tagDictionary: aValue ].
	aValue isArray ifTrue: [
			^ (aValue size > 100 and: [ aValue allSatisfy: [ :each | each isNil ] ])
				  ifTrue: [ self tag: 'nulls' with: aValue size ]
				  ifFalse: [ aValue collect: [ :each | self tag: each ] ] ].
	^ self tagLogicalValue: aValue
]

{ #category : 'private' }
AvroTaggedValue class >> tag: aName with: aJsonValue [

	^ OrderedDictionary with: aName -> aJsonValue
]

{ #category : 'private' }
AvroTaggedValue class >> tagDictionary: aDictionary [

	| keys |
	keys := aDictionary keys asArray sorted: [ :one :other | self is: one before: other ].
	^ self tag: 'map' with: (keys collect: [ :each |
				   {
					   each asString.
					   (self tag: (aDictionary at: each)) } ])
]

{ #category : 'private' }
AvroTaggedValue class >> tagLogicalValue: aValue [

	(aValue isKindOf: ScaledDecimal) ifTrue: [ ^ self tag: 'decimal' with: (self textOf: aValue) ].
	(aValue isKindOf: Date) ifTrue: [ ^ self tag: 'date' with: aValue julianDayNumber - 2440588 ].
	(aValue isKindOf: Time) ifTrue: [ ^ self tag: 'time' with: aValue asNanoSeconds // 1000 ].
	(aValue isKindOf: DateAndTime) ifTrue: [ ^ self tagMoment: (aValue - DateAndTime unixEpoch) asNanoSeconds ].
	(aValue isKindOf: UUID) ifTrue: [ ^ self tag: 'uuid' with: aValue printString ].
	(aValue isKindOf: AvroDuration) ifTrue: [
			^ self tag: 'duration' with: {
					  aValue months.
					  aValue days.
					  aValue milliseconds } ].
	^ self error: ('no tag for {1}' format: { aValue class name })
]

{ #category : 'private' }
AvroTaggedValue class >> tagMoment: aNumberOfNanoseconds [

	^ aNumberOfNanoseconds \\ 1000 = 0
		  ifTrue: [ self tag: 'timestamp' with: aNumberOfNanoseconds // 1000 ]
		  ifFalse: [ self tag: 'nanos' with: aNumberOfNanoseconds ]
]

{ #category : 'private' }
AvroTaggedValue class >> textOf: aScaledDecimal [
	"Python writes a decimal as 3.14."

	| digits scale |
	scale := aScaledDecimal scale.
	digits := (aScaledDecimal abs asFraction * (10 raisedTo: scale)) asInteger printPaddedWith: $0 to: scale + 1.
	^ String streamContents: [ :stream |
			  aScaledDecimal negative ifTrue: [ stream nextPut: $- ].
			  stream nextPutAll: (digits allButLast: scale).
			  scale > 0 ifTrue: [
					  stream nextPut: $..
					  stream nextPutAll: (digits last: scale) ] ]
]

{ #category : 'converting' }
AvroTaggedValue class >> untag: aJsonValue [

	| kind content |
	aJsonValue isArray ifTrue: [ ^ aJsonValue collect: [ :each | self untag: each ] ].
	aJsonValue isDictionary ifFalse: [ ^ aJsonValue ].
	kind := aJsonValue keys first.
	content := aJsonValue at: kind.
	kind = 'float' ifTrue: [
			^ content = 'nan'
				  ifTrue: [ Float nan ]
				  ifFalse: [ (ByteArray readHexFrom: content) reversed float64AtOffset: 0 ] ].
	kind = 'bytes' ifTrue: [ ^ ByteArray readHexFrom: content ].
	kind = 'map' ifTrue: [ ^ (content collect: [ :each | each first -> (self untag: each second) ]) asDictionary ].
	kind = 'nulls' ifTrue: [ ^ Array new: content ].
	^ self untagLogicalValue: content of: kind
]

{ #category : 'private' }
AvroTaggedValue class >> untagLogicalValue: aJsonValue of: aString [

	aString = 'decimal' ifTrue: [ ^ self decimalFrom: aJsonValue ].
	aString = 'date' ifTrue: [ ^ Date julianDayNumber: aJsonValue + 2440588 offset: DateAndTime localOffset ].
	aString = 'time' ifTrue: [ ^ Time seconds: aJsonValue // 1000000 nanoSeconds: aJsonValue \\ 1000000 * 1000 ].
	(aString = 'timestamp' or: [ aString = 'local' ]) ifTrue: [ ^ DateAndTime unixEpoch + (Duration nanoSeconds: aJsonValue * 1000) ].
	aString = 'nanos' ifTrue: [ ^ DateAndTime unixEpoch + (Duration nanoSeconds: aJsonValue) ].
	aString = 'branch' ifTrue: [ ^ AvroBranch named: aJsonValue first value: (self untag: aJsonValue second) ].
	aString = 'uuid' ifTrue: [ ^ UUID fromString: aJsonValue ].
	aString = 'duration' ifTrue: [ ^ AvroDuration months: aJsonValue first days: aJsonValue second milliseconds: aJsonValue third ].
	^ self error: ('no value for {1}' format: { aString })
]
