"
I compute the 64-bit fingerprint that the specification of Avro calls CRC-64-AVRO.

I keep the high and the low 32 bits apart, because an integer of 64 bits does not fit in a SmallInteger.

```
AvroRabinFingerprint of: '""int""' utf8Encoded
```
"
Class {
	#name : 'AvroRabinFingerprint',
	#superclass : 'Object',
	#classVars : [
		'HighTable',
		'LowTable'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'constants' }
AvroRabinFingerprint class >> emptyFingerprint [
	"The fingerprint of no bytes, which is also the polynomial."

	^ 16rC15D213AA4D7A795
]

{ #category : 'class initialization' }
AvroRabinFingerprint class >> initialize [

	| empty |
	empty := self emptyFingerprint.
	HighTable := Array new: 256.
	LowTable := Array new: 256.
	0 to: 255 do: [ :index |
			| value |
			value := index.
			8 timesRepeat: [
					value := (value bitAnd: 1) = 1
						         ifTrue: [ value >> 1 bitXor: empty ]
						         ifFalse: [ value >> 1 ] ].
			HighTable at: index + 1 put: value >> 32.
			LowTable at: index + 1 put: (value bitAnd: 16rFFFFFFFF) ]
]

{ #category : 'computing' }
AvroRabinFingerprint class >> of: aByteArray [
	"Answer a positive integer of 64 bits."

	| high low |
	high := self emptyFingerprint >> 32.
	low := self emptyFingerprint bitAnd: 16rFFFFFFFF.
	aByteArray do: [ :byte |
			| index |
			index := ((low bitXor: byte) bitAnd: 255) + 1.
			low := (low >> 8 bitOr: (high bitAnd: 255) << 24) bitXor: (LowTable at: index).
			high := high >> 8 bitXor: (HighTable at: index) ].
	^ high << 32 + low
]
