"
I am a decimal number with a fixed number of digits after the point, which is my scale. My precision is the number of all digits. The bytes have the number without its point, as a signed integer with the highest byte first.

A number that would lose digits is refused: 1/3 is no decimal, and a Float is not exact.

```
| schema |
schema := AvroSchema fromString: '{""type"":""bytes"",""logicalType"":""decimal"",""precision"":6,""scale"":2}'.
schema decode: (schema encode: 1234.5s2)
```

I take a precision up to 1000. A schema with a larger one has plain bytes.
"
Class {
	#name : 'AvroDecimalType',
	#superclass : 'AvroLogicalType',
	#instVars : [
		'precision',
		'scale',
		'factor',
		'size'
	],
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'accessing' }
AvroDecimalType class >> maximumPrecision [

	^ 1000
]

{ #category : 'accessing' }
AvroDecimalType class >> maximumSize [
	"The bytes that a number with the maximum precision needs."

	^ 420
]

{ #category : 'instance creation' }
AvroDecimalType class >> named: aString for: aSchema [

	| precision scale size |
	precision := aSchema attributes at: 'precision' ifAbsent: [ ^ nil ].
	scale := aSchema attributes at: 'scale' ifAbsent: [ 0 ].
	(precision isInteger and: [ scale isInteger and: [ precision between: 1 and: self maximumPrecision ] ]) ifFalse: [ ^ nil ].
	(scale between: 0 and: precision) ifFalse: [ ^ nil ].
	aSchema typeName = 'bytes' ifTrue: [ ^ self new setPrecision: precision scale: scale size: nil ].
	aSchema typeName = 'fixed' ifFalse: [ ^ nil ].
	size := aSchema size.
	(size between: 1 and: self maximumSize) ifFalse: [ ^ nil ].
	^ (10 raisedTo: precision) <= (1 bitShift: 8 * size - 1) ifTrue: [ self new setPrecision: precision scale: scale size: size ]
]

{ #category : 'accessing' }
AvroDecimalType class >> names [

	^ #( 'decimal' )
]

{ #category : 'testing' }
AvroDecimalType >> accepts: aValue [

	^ aValue isNumber and: [ aValue isFloat not ]
]

{ #category : 'resolving' }
AvroDecimalType >> conflictWith: aLogicalType [

	aLogicalType class = self class ifFalse: [ ^ aLogicalType conflictWithDecimal ].
	^ (precision = aLogicalType precision and: [ scale = aLogicalType scale ]) ifFalse: [
			  'the writer has decimals with {1} digits, {2} of them after the point, and the reader has {3} and {4}' format: {
					  aLogicalType precision.
					  aLogicalType scale.
					  precision.
					  scale } ]
]

{ #category : 'testing' }
AvroDecimalType >> hasSameUnitAs: aLogicalType [

	^ (super hasSameUnitAs: aLogicalType) and: [ (self conflictWith: aLogicalType) isNil ]
]

{ #category : 'converting' }
AvroDecimalType >> plainValueFor: aValue in: anEncoder [

	| integer |
	aValue isFloat ifTrue: [ ^ anEncoder fail: aValue isNot: 'a decimal, because it is not exact: a ScaledDecimal is' ].
	aValue isNumber ifFalse: [ ^ aValue ].
	integer := aValue asFraction * factor.
	integer isInteger ifFalse: [ ^ anEncoder fail: aValue isNot: ('a decimal with {1} digits after the point' format: { scale }) ].
	integer abs >= (10 raisedTo: precision) ifTrue: [
			^ anEncoder fail: aValue isNot: ('a decimal with {1} digits, {2} of them after the point' format: {
						   precision.
						   scale }) ].
	^ size ifNil: [ AvroBigDecimalType bytesFor: integer ] ifNotNil: [ AvroBigDecimalType bytesFor: integer size: size ]
]

{ #category : 'accessing' }
AvroDecimalType >> precision [

	^ precision
]

{ #category : 'accessing' }
AvroDecimalType >> scale [

	^ scale
]

{ #category : 'initialization' }
AvroDecimalType >> setPrecision: aPrecision scale: aScale size: aSize [

	precision := aPrecision.
	scale := aScale.
	size := aSize.
	factor := 10 raisedTo: aScale
]

{ #category : 'converting' }
AvroDecimalType >> valueFor: aByteArray in: aDecoder [

	aByteArray size > self class maximumSize ifTrue: [
			^ aDecoder fail: ('a decimal has {1} bytes, and only {2} are allowed' format: {
						   aByteArray size.
						   self class maximumSize }) ].
	^ ScaledDecimal newFromNumber: (AvroBigDecimalType integerFrom: aByteArray) / factor scale: scale
]
