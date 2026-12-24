"
I unpack data that was packed with deflate, the format of RFC 1951. I am made for data from strangers: I look at each length and each distance, I stop at the maximum size, and I signal an AvroDecodeError for anything that is not deflate. The streams of Pharo trust their input.

```
AvroInflater new inflate: #[ 75 4 0 ] from: 1 to: 3 maximumSize: 100
```

The names in my code are those of the RFC. The codes of a block become a table with the next ten bits as its index. An entry has the symbol and the length of its code. The few codes that are longer go bit by bit.
"
Class {
	#name : 'AvroInflater',
	#superclass : 'Object',
	#instVars : [
		'input',
		'position',
		'limit',
		'bitBuffer',
		'bitCount',
		'padding',
		'output',
		'size',
		'maximumSize'
	],
	#classInstVars : [
		'fixedLiterals',
		'fixedDistances'
	],
	#category : 'Avro-Files',
	#package : 'Avro',
	#tag : 'Files'
}

{ #category : 'tables' }
AvroInflater class >> distanceBases [

	^ #( 1 2 3 4 5 7 9 13 17 25 33 49 65 97 129 193 257 385 513 769 1025 1537 2049 3073 4097 6145 8193 12289 16385 24577 )
]

{ #category : 'tables' }
AvroInflater class >> distanceExtras [

	^ #( 0 0 0 0 1 1 2 2 3 3 4 4 5 5 6 6 7 7 8 8 9 9 10 10 11 11 12 12 13 13 )
]

{ #category : 'tables' }
AvroInflater class >> fixedDistances [

	^ fixedDistances ifNil: [ fixedDistances := AvroHuffmanTable lengths: (Array new: 30 withAll: 5) ]
]

{ #category : 'tables' }
AvroInflater class >> fixedLiterals [
	"The codes that a block can use without writing them down."

	^ fixedLiterals ifNil: [
			  | lengths |
			  lengths := Array new: 288 withAll: 8.
			  lengths from: 145 to: 256 put: 9.
			  lengths from: 257 to: 280 put: 7.
			  fixedLiterals := AvroHuffmanTable lengths: lengths ]
]

{ #category : 'tables' }
AvroInflater class >> lengthBases [
	"The lengths of the symbols 257 to 285."

	^ #( 3 4 5 6 7 8 9 10 11 13 15 17 19 23 27 31 35 43 51 59 67 83 99 115 131 163 195 227 258 )
]

{ #category : 'tables' }
AvroInflater class >> lengthExtras [
	"How many bits follow each of them, and are added."

	^ #( 0 0 0 0 0 0 0 0 1 1 1 1 2 2 2 2 3 3 3 3 4 4 4 4 5 5 5 5 0 )
]

{ #category : 'private - bits' }
AvroInflater >> checkPadding [

	bitCount < padding ifTrue: [ self failShort ]
]

{ #category : 'private - output' }
AvroInflater >> copy: aLength from: aDistance [
	"Add bytes that came before. When the distance is shorter than the length, the piece repeats itself, so I copy byte by byte."

	aDistance > size ifTrue: [ ^ self fail: 'a piece should come again that was never there' ].
	size + aLength > output size ifTrue: [ self makeRoomFor: aLength ].
	(aLength > 20 and: [ aDistance >= aLength ])
		ifTrue: [
				output
					replaceFrom: size + 1
					to: size + aLength
					with: output
					startingAt: size - aDistance + 1 ]
		ifFalse: [
				| bytes |
				bytes := output.
				size + 1 to: size + aLength do: [ :index | bytes at: index put: (bytes at: index - aDistance) ] ].
	size := size + aLength
]

{ #category : 'unpacking' }
AvroInflater >> copyStoredBlock [
	"The bytes are there as they are, after their number and its complement."

	| length start |
	self nextBits: (bitCount bitAnd: 7).
	length := self nextBits: 16.
	(length bitXor: 16rFFFF) = (self nextBits: 16) ifFalse: [ ^ self fail: 'the length of a stored block is wrong' ].
	self checkPadding.
	start := position - (bitCount - padding // 8).
	start + length - 1 > limit ifTrue: [ ^ self failShort ].
	self makeRoomFor: length.
	output
		replaceFrom: size + 1
		to: size + length
		with: input
		startingAt: start.
	size := size + length.
	position := start + length.
	bitBuffer := bitCount := padding := 0
]

{ #category : 'error handling' }
AvroInflater >> fail: aReason [

	^ AvroDecodeError signal: ('the deflate data is damaged: {1}' format: { aReason })
]

{ #category : 'error handling' }
AvroInflater >> failCode [

	^ self fail: 'a code does not exist'
]

{ #category : 'error handling' }
AvroInflater >> failShort [

	^ self fail: 'it ends too early'
]

{ #category : 'private - bits' }
AvroInflater >> fillBits [
	"Take the next bytes, so that at least 28 bits are there. After the end of the input I add zeros and count them: they may be looked at, but not used."

	position + 3 <= limit ifTrue: [
			bitBuffer := bitBuffer + ((input uint32AtOffset: position - 1) bitShift: bitCount).
			position := position + 4.
			bitCount := bitCount + 32.
			^ self ].
	[ bitCount < 28 ] whileTrue: [
			position <= limit
				ifTrue: [
						bitBuffer := bitBuffer + ((input at: position) bitShift: bitCount).
						position := position + 1 ]
				ifFalse: [
						padding := padding + 8.
						padding > 64 ifTrue: [ ^ self failShort ] ].
			bitCount := bitCount + 8 ]
]

{ #category : 'unpacking' }
AvroInflater >> inflate: aByteArray from: start to: end maximumSize: anInteger [
	"Answer the unpacked bytes."

	| isLast |
	input := aByteArray.
	position := start.
	limit := end.
	bitBuffer := bitCount := padding := size := 0.
	maximumSize := anInteger.
	output := ByteArray new: (end - start + 1 * 4 min: anInteger).
	[
		isLast := (self nextBits: 1) = 1.
		self inflateBlock: (self nextBits: 2).
		isLast ] whileFalse.
	^ output copyFrom: 1 to: size
]

{ #category : 'unpacking' }
AvroInflater >> inflateBlock: aType [

	aType = 0 ifTrue: [ ^ self copyStoredBlock ].
	aType = 1 ifTrue: [ ^ self inflateWith: self class fixedLiterals and: self class fixedDistances ].
	aType = 2 ifTrue: [ ^ self inflateDynamicBlock ].
	self fail: 'a block has the type 3, which does not exist'
]

{ #category : 'unpacking' }
AvroInflater >> inflateDynamicBlock [
	"The block begins with the lengths of its codes, which are packed themselves."

	| literalCount distanceCount lengths |
	literalCount := (self nextBits: 5) + 257.
	distanceCount := (self nextBits: 5) + 1.
	literalCount > 286 ifTrue: [ ^ self fail: 'a block has too many codes' ].
	lengths := self readLengths: literalCount + distanceCount with: self readTableOfLengths.
	(lengths at: 257) = 0 ifTrue: [ ^ self fail: 'a block has no code for its end' ].
	self inflateWith: (self tableFrom: (lengths first: literalCount)) and: (self tableFrom: (lengths allButFirst: literalCount))
]

{ #category : 'unpacking' }
AvroInflater >> inflateWith: aLiteralTable and: aDistanceTable [
	"This is the main loop, so I send no message that I can do without. A symbol up to 255 is a byte. 256 ends the block. The others are the length of a piece that comes again, and its distance follows. The refill leaves at least 28 bits: a length takes 20 of them at most, and a distance 28."

	| literals distances lengthBases lengthExtras distanceBases distanceExtras |
	literals := aLiteralTable entries.
	distances := aDistanceTable entries.
	lengthBases := self class lengthBases.
	lengthExtras := self class lengthExtras.
	distanceBases := self class distanceBases.
	distanceExtras := self class distanceExtras.
	[
		| entry symbol |
		bitCount < 28 ifTrue: [ self fillBits ].
		entry := literals at: (bitBuffer bitAnd: 1023) + 1.
		entry = 0 ifTrue: [ (entry := aLiteralTable entryFor: bitBuffer) = 0 ifTrue: [ ^ self failCode ] ].
		bitBuffer := bitBuffer bitShift: 0 - (entry bitAnd: 15).
		bitCount := bitCount - (entry bitAnd: 15).
		symbol := entry bitShift: -4.
		symbol < 256
			ifTrue: [
					size = output size ifTrue: [ self makeRoomFor: 1 ].
					size := size + 1.
					output at: size put: symbol ]
			ifFalse: [
					| length distance extra |
					symbol = 256 ifTrue: [ ^ self checkPadding ].
					symbol > 285 ifTrue: [ ^ self failCode ].
					extra := lengthExtras at: symbol - 256.
					length := (lengthBases at: symbol - 256) + (bitBuffer bitAnd: (1 bitShift: extra) - 1).
					bitBuffer := bitBuffer bitShift: 0 - extra.
					bitCount := bitCount - extra.
					bitCount < 28 ifTrue: [ self fillBits ].
					entry := distances at: (bitBuffer bitAnd: 1023) + 1.
					entry = 0 ifTrue: [ (entry := aDistanceTable entryFor: bitBuffer) = 0 ifTrue: [ ^ self failCode ] ].
					bitBuffer := bitBuffer bitShift: 0 - (entry bitAnd: 15).
					bitCount := bitCount - (entry bitAnd: 15).
					symbol := entry bitShift: -4.
					symbol > 29 ifTrue: [ ^ self failCode ].
					extra := distanceExtras at: symbol + 1.
					distance := (distanceBases at: symbol + 1) + (bitBuffer bitAnd: (1 bitShift: extra) - 1).
					bitBuffer := bitBuffer bitShift: 0 - extra.
					bitCount := bitCount - extra.
					self copy: length from: distance ] ] repeat
]

{ #category : 'private - output' }
AvroInflater >> makeRoomFor: aCount [

	size + aCount <= output size ifTrue: [ ^ self ].
	size + aCount > maximumSize ifTrue: [ ^ self fail: ('there are more than {1} bytes when unpacked' format: { maximumSize }) ].
	output := output grownBy: ((output size max: aCount) min: maximumSize - output size)
]

{ #category : 'private - bits' }
AvroInflater >> nextBits: aCount [

	| bits |
	bitCount < aCount ifTrue: [ self fillBits ].
	bits := bitBuffer bitAnd: (1 bitShift: aCount) - 1.
	bitBuffer := bitBuffer bitShift: aCount negated.
	bitCount := bitCount - aCount.
	^ bits
]

{ #category : 'private - bits' }
AvroInflater >> nextSymbolOf: aTable [

	| entry |
	bitCount < 28 ifTrue: [ self fillBits ].
	entry := aTable entryFor: bitBuffer.
	entry = 0 ifTrue: [ ^ self failCode ].
	self nextBits: (entry bitAnd: 15).
	^ entry bitShift: -4
]

{ #category : 'private - tables' }
AvroInflater >> readLengths: aCount with: aTable [
	"The symbols 16 to 18 repeat a length."

	| lengths index |
	lengths := Array new: aCount withAll: 0.
	index := 0.
	[ index < aCount ] whileTrue: [
			| symbol value times |
			symbol := self nextSymbolOf: aTable.
			value := 0.
			times := 1.
			symbol < 16 ifTrue: [ value := symbol ].
			symbol = 16 ifTrue: [
					index = 0 ifTrue: [ ^ self fail: 'the first length of a code repeats the one before' ].
					value := lengths at: index.
					times := (self nextBits: 2) + 3 ].
			symbol = 17 ifTrue: [ times := (self nextBits: 3) + 3 ].
			symbol = 18 ifTrue: [ times := (self nextBits: 7) + 11 ].
			index + times > aCount ifTrue: [ ^ self fail: 'there are more lengths than codes' ].
			lengths from: index + 1 to: index + times put: value.
			index := index + times ].
	^ lengths
]

{ #category : 'private - tables' }
AvroInflater >> readTableOfLengths [

	| lengths count |
	count := (self nextBits: 4) + 4.
	lengths := Array new: 19 withAll: 0.
	#( 16 17 18 0 8 7 9 6 10 5 11 4 12 3 13 2 14 1 15 )
		from: 1
		to: count
		do: [ :each | lengths at: each + 1 put: (self nextBits: 3) ].
	^ self tableFrom: lengths
]

{ #category : 'private - tables' }
AvroInflater >> tableFrom: lengths [

	^ (AvroHuffmanTable lengths: lengths) ifNil: [ self fail: 'the lengths of the codes do not fit together' ]
]
