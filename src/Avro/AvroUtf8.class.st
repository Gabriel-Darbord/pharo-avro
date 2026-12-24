"
I turn strings into UTF-8 and back, and I answer nil for what is not allowed: a byte that does not belong there, a character written with more bytes than it needs, half of a surrogate pair, or a number above 10FFFF.

```
AvroUtf8 decode: #[ 195 169 ] from: 1 to: 2
```
"
Class {
	#name : 'AvroUtf8',
	#superclass : 'Object',
	#category : 'Avro-Binary',
	#package : 'Avro',
	#tag : 'Binary'
}

{ #category : 'converting' }
AvroUtf8 class >> decode: aByteArray from: start to: end [
	"Answer the string, or nil when the bytes are not valid."

	| result position |
	result := WriteStream on: (String new: end - start + 1).
	position := start.
	[ position <= end ] whileTrue: [
			| byte |
			byte := aByteArray at: position.
			byte < 128
				ifTrue: [
						result nextPut: (Character value: byte).
						position := position + 1 ]
				ifFalse: [
						| size code |
						size := self sizeFrom: byte.
						(size = 0 or: [ position + size - 1 > end ]) ifTrue: [ ^ nil ].
						code := byte bitAnd: (127 bitShift: size negated).
						1 to: size - 1 do: [ :offset |
								| next |
								next := aByteArray at: position + offset.
								(next bitAnd: 192) = 128 ifFalse: [ ^ nil ].
								code := (code bitShift: 6) + (next bitAnd: 63) ].
						(self isValid: code size: size) ifFalse: [ ^ nil ].
						result nextPut: (Character value: code).
						position := position + size ] ].
	^ result contents
]

{ #category : 'converting' }
AvroUtf8 class >> encode: aString [
	"Answer the bytes, or nil when a character has none."

	^ ByteArray new: aString size * 2 streamContents: [ :stream |
			  aString do: [ :char |
					  | code |
					  code := char asInteger.
					  code < 128
						  ifTrue: [ stream nextPut: code ]
						  ifFalse: [ (self encode: code on: stream) ifFalse: [ ^ nil ] ] ] ]
]

{ #category : 'private' }
AvroUtf8 class >> encode: code on: aStream [
	"Say whether the character has a form in UTF-8."

	code < 16r800 ifTrue: [
			aStream
				nextPut: 192 + (code bitShift: -6);
				nextPut: 128 + (code bitAnd: 63).
			^ true ].
	(self isValid: code size: (code < 16r10000
			  ifTrue: [ 3 ]
			  ifFalse: [ 4 ])) ifFalse: [ ^ false ].
	code < 16r10000
		ifTrue: [ aStream nextPut: 224 + (code bitShift: -12) ]
		ifFalse: [
				aStream
					nextPut: 240 + (code bitShift: -18);
					nextPut: 128 + ((code bitShift: -12) bitAnd: 63) ].
	aStream
		nextPut: 128 + ((code bitShift: -6) bitAnd: 63);
		nextPut: 128 + (code bitAnd: 63).
	^ true
]

{ #category : 'private' }
AvroUtf8 class >> isValid: code size: aSize [

	aSize = 2 ifTrue: [ ^ code >= 128 ].
	aSize = 3 ifTrue: [ ^ code >= 16r800 and: [ (code between: 16rD800 and: 16rDFFF) not ] ].
	^ code between: 16r10000 and: 16r10FFFF
]

{ #category : 'private' }
AvroUtf8 class >> sizeFrom: aByte [
	"Answer how many bytes the character has that begins with this one, or 0 when none can."

	aByte < 194 ifTrue: [ ^ 0 ].
	aByte < 224 ifTrue: [ ^ 2 ].
	aByte < 240 ifTrue: [ ^ 3 ].
	^ aByte < 245
		  ifTrue: [ 4 ]
		  ifFalse: [ 0 ]
]
