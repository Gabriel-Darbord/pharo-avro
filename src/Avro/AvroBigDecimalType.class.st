"
I am a decimal number that brings its own scale. The bytes have the number without its point, and then the scale.

```
| schema |
schema := AvroSchema fromString: '{""type"":""bytes"",""logicalType"":""big-decimal""}'.
schema decode: (schema encode: 1234.5s2)
```
"
Class {
	#name : 'AvroBigDecimalType',
	#superclass : 'AvroLogicalType',
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'converting' }
AvroBigDecimalType class >> bytesFor: anInteger [
	"Answer the smallest signed form, with the highest byte first."

	| size |
	size := (anInteger negative
		         ifTrue: [ -1 - anInteger ]
		         ifFalse: [ anInteger ]) highBit // 8 + 1.
	^ self bytesFor: anInteger size: size
]

{ #category : 'converting' }
AvroBigDecimalType class >> bytesFor: anInteger size: aSize [
	"Answer the signed form with the highest byte first. The number has to fit."

	| bytes rest |
	bytes := ByteArray new: aSize.
	rest := anInteger negative
		        ifTrue: [ anInteger + (1 bitShift: 8 * aSize) ]
		        ifFalse: [ anInteger ].
	1 to: aSize do: [ :index | bytes at: aSize + 1 - index put: (rest byteAt: index) ].
	^ bytes
]

{ #category : 'converting' }
AvroBigDecimalType class >> integerFrom: aByteArray [
	"Answer the signed number whose highest byte is the first one. No byte at all is 0."

	| integer |
	aByteArray isEmpty ifTrue: [ ^ 0 ].
	integer := aByteArray asInteger.
	^ aByteArray first >= 128
		  ifTrue: [ integer - (1 bitShift: 8 * aByteArray size) ]
		  ifFalse: [ integer ]
]

{ #category : 'accessing' }
AvroBigDecimalType class >> maximumScale [
	"A few bytes could otherwise ask for a number with two billion digits after the point."

	^ 1000
]

{ #category : 'instance creation' }
AvroBigDecimalType class >> named: aString for: aSchema [

	^ aSchema typeName = 'bytes' ifTrue: [ self new ]
]

{ #category : 'accessing' }
AvroBigDecimalType class >> names [

	^ #( 'big-decimal' )
]

{ #category : 'testing' }
AvroBigDecimalType >> accepts: aValue [

	^ aValue isNumber and: [ aValue isFloat not ]
]

{ #category : 'resolving' }
AvroBigDecimalType >> conflictWith: aLogicalType [

	^ (aLogicalType isKindOf: AvroDecimalType) ifTrue: [ 'the writer has a decimal, and the reader a big-decimal' ]
]

{ #category : 'resolving' }
AvroBigDecimalType >> conflictWithDecimal [

	^ 'the writer has a big-decimal, and the reader a decimal'
]

{ #category : 'converting' }
AvroBigDecimalType >> plainValueFor: aValue in: anEncoder [
	"I refuse a number that is too long for the reader too."

	| fraction scale bytes |
	aValue isFloat ifTrue: [ ^ anEncoder fail: aValue isNot: 'a decimal, because it is not exact: a ScaledDecimal is' ].
	aValue isNumber ifFalse: [ ^ aValue ].
	fraction := aValue asFraction.
	scale := self scaleOf: aValue.
	(scale <= self class maximumScale and: [ (fraction * (10 raisedTo: scale)) isInteger ]) ifFalse: [
		^ anEncoder fail: aValue isNot: 'a decimal with at most 1000 digits after the point' ].
	bytes := self class bytesFor: fraction * (10 raisedTo: scale).
	bytes size > AvroDecimalType maximumSize ifTrue: [
		^ anEncoder fail: aValue isNot: ('a decimal of at most {1} bytes' format: { AvroDecimalType maximumSize }) ].
	^ AvroEncoder new
		  writeBytes: bytes;
		  writeLong: scale;
		  contents
]

{ #category : 'private' }
AvroBigDecimalType >> scaleOf: aNumber [
	"Answer the number of digits after the point: those that a ScaledDecimal shows, and more when it has more. A fraction has a decimal form only when its denominator has no factors but 2 and 5, and then it needs at most as many digits as the denominator has bits."

	| scale denominator |
	scale := (aNumber isKindOf: ScaledDecimal)
		         ifTrue: [ aNumber scale ]
		         ifFalse: [ 0 ].
	denominator := aNumber asFraction denominator.
	[ (10 raisedTo: scale) \\ denominator = 0 or: [ scale > self class maximumScale ] ] whileFalse: [ scale := scale + 1 ].
	^ scale
]

{ #category : 'converting' }
AvroBigDecimalType >> valueFor: aByteArray in: aDecoder [

	| parts bytes scale |
	parts := AvroDecoder on: aByteArray.
	[
		bytes := parts readBytes.
		scale := parts readInt.
		parts checkAtEnd ]
		on: AvroDecodeError
		do: [ :error | ^ aDecoder fail: 'the bytes are no big-decimal: ' , error reason ].
	bytes size > AvroDecimalType maximumSize ifTrue: [
			^ aDecoder fail: ('a decimal has {1} bytes, and only {2} are allowed' format: {
						   bytes size.
						   AvroDecimalType maximumSize }) ].
	(scale between: 0 and: self class maximumScale) ifFalse: [
			^ aDecoder fail: ('a big-decimal has the scale {1}, and it should be from 0 to {2}' format: {
						   scale.
						   self class maximumScale }) ].
	^ ScaledDecimal newFromNumber: (self class integerFrom: bytes) / (10 raisedTo: scale) scale: scale
]
