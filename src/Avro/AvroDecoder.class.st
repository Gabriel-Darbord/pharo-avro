"
I read values from the bytes of a ByteArray, one after the other.

```
| decoder schema |
schema := AvroSchema fromString: '""int""'.
decoder := AvroDecoder on: #[ 2 4 6 ].
Array streamContents: [ :out | [ decoder atEnd ] whileFalse: [ out nextPut: (decoder decode: schema) ] ]
```

The bytes may come from a stranger, so I trust none of them. A length is compared with the bytes that are left before anything is made for it. Some values take no byte at all, such as null or a record without fields, and an array can claim any number of them: I read maximumFreeValues of them for each value that I am asked for, and no more. That is a million at first.

keepsBranches says that I answer an AvroBranch for a union, which tells in which branch the value was.
"
Class {
	#name : 'AvroDecoder',
	#superclass : 'AvroCoder',
	#instVars : [
		'limit',
		'freeValues',
		'keepsBranches',
		'maximumFreeValues'
	],
	#category : 'Avro-Binary',
	#package : 'Avro',
	#tag : 'Binary'
}

{ #category : 'instance creation' }
AvroDecoder class >> on: aByteArray [

	^ self new
		  on: aByteArray;
		  yourself
]

{ #category : 'testing' }
AvroDecoder >> atEnd [

	^ position > limit
]

{ #category : 'decoding' }
AvroDecoder >> checkAtEnd [

	self atEnd ifFalse: [ self fail: ('{1} bytes are left after the value' format: { self remaining }) ]
]

{ #category : 'blocks' }
AvroDecoder >> checkCount: aCount of: aMinimumSize [
	"Each item takes at least the given number of bytes, so a count that is too large is found before the first item is read."

	aCount * aMinimumSize > self remaining ifTrue: [
			^ self fail: ('a block should have {1} items, and only {2} bytes are left' format: {
						   aCount.
						   self remaining }) ].
	aMinimumSize = 0 ifTrue: [ self countFreeValues: aCount ]
]

{ #category : 'blocks' }
AvroDecoder >> countFreeValues: anInteger [
	"Take note of values that need no byte. Without a limit, a few bytes could ask for all the memory."

	freeValues := freeValues + anInteger.
	freeValues > maximumFreeValues ifTrue: [
		self fail: ('there are more than {1} values that take no byte' format: { maximumFreeValues }) ]
]

{ #category : 'decoding' }
AvroDecoder >> decode: aSchema [
	"Answer the next value."

	depth := 0.
	freeValues := 0.
	^ aSchema readFrom: self
]

{ #category : 'decoding' }
AvroDecoder >> decodeJson: aSchema [
	"Answer the next value in its JSON form: strings, numbers, arrays and dictionaries."

	depth := 0.
	freeValues := 0.
	^ aSchema readJsonFrom: self
]

{ #category : 'error handling' }
AvroDecoder >> errorClass [

	^ AvroDecodeError
]

{ #category : 'error handling' }
AvroDecoder >> failShort: aDescription [

	^ self fail: ('the data ends where {1} should be' format: { aDescription })
]

{ #category : 'initialization' }
AvroDecoder >> initialize [

	super initialize.
	keepsBranches := false.
	maximumFreeValues := 1000000.
	self on: #[  ]
]

{ #category : 'accessing' }
AvroDecoder >> keepsBranches [

	^ keepsBranches
]

{ #category : 'accessing' }
AvroDecoder >> keepsBranches: aBoolean [

	keepsBranches := aBoolean
]

{ #category : 'accessing' }
AvroDecoder >> maximumFreeValues [

	^ maximumFreeValues
]

{ #category : 'accessing' }
AvroDecoder >> maximumFreeValues: anInteger [
	"How many values that take no byte can be in one value."

	maximumFreeValues := anInteger
]

{ #category : 'initialization' }
AvroDecoder >> on: aByteArray [

	self on: aByteArray from: 1 to: aByteArray size
]

{ #category : 'initialization' }
AvroDecoder >> on: aByteArray from: start to: end [

	bytes := aByteArray.
	position := start.
	limit := end.
	depth := 0.
	freeValues := 0
]

{ #category : 'accessing' }
AvroDecoder >> position [
	"The index of the next byte."

	^ position
]

{ #category : 'accessing' }
AvroDecoder >> position: anInteger [

	position := anInteger
]

{ #category : 'blocks' }
AvroDecoder >> readBlockSize [

	^ self readSizeOf: 'a block of an array or a map'
]

{ #category : 'reading' }
AvroDecoder >> readBoolean [

	| byte |
	position > limit ifTrue: [ ^ self failShort: 'a boolean' ].
	byte := bytes at: position.
	byte > 1 ifTrue: [ ^ self fail: ('a boolean is the byte 0 or 1, not {1}' format: { byte }) ].
	position := position + 1.
	^ byte = 1
]

{ #category : 'reading' }
AvroDecoder >> readBytes [

	^ self readFixed: (self readSizeOf: 'the bytes')
]

{ #category : 'blocks' }
AvroDecoder >> readCountOfItemsOf: aMinimumSize [
	"Answer the number of items in the next block of an array or a map, and 0 at its end."

	| count |
	count := self readLong.
	count = 0 ifTrue: [ ^ 0 ].
	count < 0 ifTrue: [
			count := count negated.
			self readBlockSize ].
	self checkCount: count of: aMinimumSize.
	^ count
]

{ #category : 'records' }
AvroDecoder >> readDefaultOf: aField [
	"Answer the default of the field, from its own bytes."

	| myBytes myPosition myLimit |
	myBytes := bytes.
	myPosition := position.
	myLimit := limit.
	bytes := aField defaultBytes.
	position := 1.
	limit := bytes size.
	^ [ aField type readFrom: self ] ensure: [
			  bytes := myBytes.
			  position := myPosition.
			  limit := myLimit ]
]

{ #category : 'reading' }
AvroDecoder >> readDouble [

	| value |
	position + 7 > limit ifTrue: [ ^ self failShort: 'a double' ].
	value := bytes float64AtOffset: position - 1.
	position := position + 8.
	^ value
]

{ #category : 'reading' }
AvroDecoder >> readFixed: aSize [

	| value |
	position + aSize - 1 > limit ifTrue: [ ^ self failShort: 'a fixed' ].
	value := ByteArray new: aSize.
	value
		replaceFrom: 1
		to: aSize
		with: bytes
		startingAt: position.
	position := position + aSize.
	^ value
]

{ #category : 'reading' }
AvroDecoder >> readFloat [

	| value |
	position + 3 > limit ifTrue: [ ^ self failShort: 'a float' ].
	value := bytes float32AtOffset: position - 1.
	position := position + 4.
	^ value
]

{ #category : 'reading' }
AvroDecoder >> readInt [

	| byte value |
	position > limit ifTrue: [ ^ self failShort: 'an int' ].
	byte := bytes at: position.
	byte < 128 ifTrue: [
			position := position + 1.
			^ (byte bitAnd: 1) = 0
				  ifTrue: [ byte bitShift: -1 ]
				  ifFalse: [ -1 - (byte bitShift: -1) ] ].
	value := self readVariableLength: 'an int' maximum: 5.
	value > 16rFFFFFFFF ifTrue: [ ^ self fail: 'an int has more than 32 bits' ].
	^ (value bitAnd: 1) = 0
		  ifTrue: [ value bitShift: -1 ]
		  ifFalse: [ -1 - (value bitShift: -1) ]
]

{ #category : 'reading' }
AvroDecoder >> readLong [

	| byte value |
	position > limit ifTrue: [ ^ self failShort: 'a long' ].
	byte := bytes at: position.
	byte < 128 ifTrue: [
			position := position + 1.
			^ (byte bitAnd: 1) = 0
				  ifTrue: [ byte bitShift: -1 ]
				  ifFalse: [ -1 - (byte bitShift: -1) ] ].
	value := self readVariableLength: 'a long' maximum: 10.
	value > 16rFFFFFFFFFFFFFFFF ifTrue: [ ^ self fail: 'a long has more than 64 bits' ].
	^ (value bitAnd: 1) = 0
		  ifTrue: [ value bitShift: -1 ]
		  ifFalse: [ -1 - (value bitShift: -1) ]
]

{ #category : 'reading' }
AvroDecoder >> readSizeOf: aDescription [
	"Answer the length that comes before bytes and strings. It is never more than what is left."

	| size |
	size := self readLong.
	size < 0 ifTrue: [ ^ self fail: ('{1} has a negative length' format: { aDescription }) ].
	size > (limit - position + 1) ifTrue: [
			^ self fail: ('{1} should have {2} bytes, and only {3} are left' format: {
						   aDescription.
						   size.
						   self remaining }) ].
	^ size
]

{ #category : 'reading' }
AvroDecoder >> readString [
	"Almost all strings are ASCII, so I copy the bytes and look afterwards."

	| size string |
	size := self readSizeOf: 'the string'.
	string := String new: size.
	string
		replaceFrom: 1
		to: size
		with: bytes
		startingAt: position.
	string isAsciiString ifFalse: [
			string := (AvroUtf8 decode: bytes from: position to: position + size - 1) ifNil: [
				          ^ self fail: 'the bytes of a string are not UTF-8' ] ].
	position := position + size.
	^ string
]

{ #category : 'reading' }
AvroDecoder >> readVariableLength: aDescription maximum: maximumSize [
	"Answer the positive integer whose groups of seven bits come lowest first. The highest bit of a byte says that another one follows."

	| value shift last byte |
	value := 0.
	shift := 0.
	last := position + maximumSize - 1.
	[
		position > limit ifTrue: [ ^ self failShort: aDescription ].
		position > last ifTrue: [
				^ self fail: ('{1} has more than {2} bytes' format: {
							   aDescription.
							   maximumSize }) ].
		byte := bytes at: position.
		position := position + 1.
		value := value bitOr: ((byte bitAnd: 127) bitShift: shift).
		shift := shift + 7.
		byte < 128 ] whileFalse.
	^ value
]

{ #category : 'records' }
AvroDecoder >> recordOf: aRecordSchema values: anArray [
	"Answer an object of the class that is mapped to the record, or an AvroRecord."

	^ (self mappingOf: aRecordSchema)
		  ifNil: [ AvroRecord schema: aRecordSchema values: anArray ]
		  ifNotNil: [ :mapping | mapping objectWith: anArray ]
]

{ #category : 'accessing' }
AvroDecoder >> remaining [
	"The number of bytes that are not read yet."

	^ limit - position + 1
]

{ #category : 'decoding' }
AvroDecoder >> skip: aSchema [
	"Go over the next value."

	depth := 0.
	freeValues := 0.
	aSchema skipIn: self
]

{ #category : 'blocks' }
AvroDecoder >> skipBlocksOf: aMinimumSize with: aBlock [
	"Go over an array or a map. A block that gives its size is skipped as a whole, any other item by item."

	| count |
	[ (count := self readLong) = 0 ] whileFalse: [
			count < 0
				ifTrue: [ self skipSizedBlockOf: count negated items: aMinimumSize ]
				ifFalse: [
						self checkCount: count of: aMinimumSize.
						count timesRepeat: aBlock ] ]
]

{ #category : 'blocks' }
AvroDecoder >> skipBytes: aSize [

	position + aSize - 1 > limit ifTrue: [ ^ self failShort: 'a value' ].
	position := position + aSize
]

{ #category : 'blocks' }
AvroDecoder >> skipSizedBlockOf: aCount items: aMinimumSize [

	| size |
	size := self readBlockSize.
	(aCount * aMinimumSize > size or: [ aMinimumSize = 0 and: [ size > 0 ] ]) ifTrue: [
			^ self fail: ('a block of {1} items cannot have {2} bytes' format: {
						   aCount.
						   size }) ].
	aMinimumSize = 0 ifTrue: [ self countFreeValues: aCount ].
	position := position + size
]
