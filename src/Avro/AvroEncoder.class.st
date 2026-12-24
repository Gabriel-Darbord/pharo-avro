"
I write values as bytes, one after the other. My contents are the bytes.

```
| encoder schema |
schema := AvroSchema fromString: '""int""'.
encoder := AvroEncoder new.
#( 1 2 3 ) do: [ :each | encoder encode: each as: schema ].
encoder contents
```
"
Class {
	#name : 'AvroEncoder',
	#superclass : 'AvroCoder',
	#category : 'Avro-Binary',
	#package : 'Avro',
	#tag : 'Binary'
}

{ #category : 'accessing' }
AvroEncoder >> contents [

	^ bytes copyFrom: 1 to: position
]

{ #category : 'encoding' }
AvroEncoder >> encode: aValue as: aSchema [
	"Add a value to my bytes. After an error I am as I was before."

	| start |
	start := position.
	depth := 0.
	[ aSchema write: aValue on: self ] ifCurtailed: [ position := start ]
]

{ #category : 'error handling' }
AvroEncoder >> errorClass [

	^ AvroEncodeError
]

{ #category : 'private' }
AvroEncoder >> grow: aSize [

	bytes := bytes grownBy: (bytes size max: aSize)
]

{ #category : 'initialization' }
AvroEncoder >> initialize [

	super initialize.
	bytes := ByteArray new: 64.
	position := 0
]

{ #category : 'initialization' }
AvroEncoder >> reset [
	"Forget what I wrote, and keep the memory for what comes next."

	position := 0.
	depth := 0
]

{ #category : 'accessing' }
AvroEncoder >> size [
	"The number of bytes that I wrote."

	^ position
]

{ #category : 'accessing' }
AvroEncoder >> truncateTo: aSize [
	"Forget what I wrote after the first bytes."

	position := aSize
]

{ #category : 'writing' }
AvroEncoder >> writeBoolean: aBoolean [

	self writeByte: (aBoolean
			 ifTrue: [ 1 ]
			 ifFalse: [ 0 ])
]

{ #category : 'writing' }
AvroEncoder >> writeByte: aByte [

	position = bytes size ifTrue: [ self grow: 1 ].
	position := position + 1.
	bytes at: position put: aByte
]

{ #category : 'writing' }
AvroEncoder >> writeBytes: aByteArray [

	self writeLong: aByteArray size.
	self writeFixed: aByteArray
]

{ #category : 'writing' }
AvroEncoder >> writeDouble: aFloat [

	position + 8 > bytes size ifTrue: [ self grow: 8 ].
	bytes float64AtOffset: position put: aFloat.
	position := position + 8
]

{ #category : 'writing' }
AvroEncoder >> writeFixed: aByteArray [
	"Add bytes without their length."

	| size |
	size := aByteArray size.
	position + size > bytes size ifTrue: [ self grow: size ].
	bytes
		replaceFrom: position + 1
		to: position + size
		with: aByteArray
		startingAt: 1.
	position := position + size
]

{ #category : 'writing' }
AvroEncoder >> writeFloat: aFloat [

	position + 4 > bytes size ifTrue: [ self grow: 4 ].
	bytes float32AtOffset: position put: aFloat.
	(aFloat isFinite and: [ (bytes float32AtOffset: position) isInfinite ]) ifTrue: [
		^ self fail: ('{1} is too large for 32 bits' format: { aFloat }) ].
	position := position + 4
]

{ #category : 'writing' }
AvroEncoder >> writeLong: anInteger [
	"Integers near zero are short: the sign goes to the lowest bit, then come groups of seven bits, the lowest first."

	| rest |
	position + 10 > bytes size ifTrue: [ self grow: 10 ].
	rest := anInteger >= 0
		        ifTrue: [ anInteger bitShift: 1 ]
		        ifFalse: [ (-1 - anInteger bitShift: 1) + 1 ].
	[ rest < 128 ] whileFalse: [
			position := position + 1.
			bytes at: position put: ((rest bitAnd: 127) bitOr: 128).
			rest := rest bitShift: -7 ].
	position := position + 1.
	bytes at: position put: rest
]

{ #category : 'writing' }
AvroEncoder >> writeString: aString [

	aString isAsciiString ifTrue: [
			^ self writeBytes: (aString isWideString
					   ifTrue: [ aString asByteArray ]
					   ifFalse: [ aString ]) ].
	self writeBytes:
		((AvroUtf8 encode: aString) ifNil: [ ^ self fail: 'the string has half of a surrogate pair, which is not a character' ])
]
