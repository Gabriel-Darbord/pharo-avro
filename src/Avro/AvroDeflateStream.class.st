"
I pack the bytes of a block with deflate. My superclass chooses the codes and writes them. I look for the pieces that came before, which takes most of the time.

My superclass looks at up to 4096 earlier places for each piece. I look at 16, and I take the first good piece instead of one that may begin a byte later. The result is some percent larger, and packing takes a quarter of the time. All bytes are there when I begin, so I need no window that moves.

```
(AvroDeflateStream on: ByteArray new) pack: #[ 1 2 3 1 2 3 1 2 3 1 2 3 ]
```

- newest: for each hash of three bytes, the last place that had it
- older: for each of the last 32768 places, the one before it with the same hash
- distance: how far back the piece begins that I found last
"
Class {
	#name : 'AvroDeflateStream',
	#superclass : 'ZipWriteStream',
	#instVars : [
		'newest',
		'older',
		'distance'
	],
	#category : 'Avro-Codecs',
	#package : 'Avro',
	#tag : 'Codecs'
}

{ #category : 'private' }
AvroDeflateStream >> lengthOfPieceAt: aPlace from: anEarlierPlace [
	"Answer how many bytes come again, at most 258, and keep how far back they are. Look at 16 earlier places, from the nearest one on. An entry of older that is not smaller than the one before belongs to a later place, and ends the search."

	| bytes place limit longest steps |
	bytes := collection.
	place := anEarlierPlace.
	limit := position - aPlace.
	limit > 258 ifTrue: [ limit := 258 ].
	longest := 2.
	steps := 16.
	[ steps > 0 and: [ longest < limit and: [ place >= 0 and: [ aPlace - place <= 32768 ] ] ] ] whileTrue: [
			| next |
			(bytes at: place + longest + 1) = (bytes at: aPlace + longest + 1) ifTrue: [
					| length |
					length := 0.
					[ length < limit and: [ (bytes at: place + length + 1) = (bytes at: aPlace + length + 1) ] ] whileTrue: [
						length := length + 1 ].
					length > longest ifTrue: [
							longest := length.
							distance := aPlace - place ] ].
			next := older at: (place bitAnd: 32767) + 1.
			place := next < place
				         ifTrue: [ next ]
				         ifFalse: [ -1 ].
			steps := steps - 1 ].
	^ longest
]

{ #category : 'private' }
AvroDeflateStream >> noteAt: aPlace [
	"Remember the place, and answer the last one before it with the same hash, or -1."

	| hash before |
	hash := (((collection at: aPlace + 1) bitShift: 10) bitXor:
		         (((collection at: aPlace + 2) bitShift: 5) bitXor: (collection at: aPlace + 3))) bitAnd: 32767.
	before := newest at: hash + 1.
	newest at: hash + 1 put: aPlace.
	older at: (aPlace bitAnd: 32767) + 1 put: before.
	^ before
]

{ #category : 'packing' }
AvroDeflateStream >> pack: aByteArray [
	"Answer the packed bytes. Places count from zero, as in my superclass."

	| here last |
	collection := aByteArray.
	position := aByteArray size.
	blockStart := 0.
	newest := Array new: 32768 withAll: -1.
	older := Array new: 32768 withAll: -1.
	here := 0.
	last := position - 3.
	[ here < position ] whileTrue: [
			| length isFull |
			length := here > last
				          ifTrue: [ 0 ]
				          ifFalse: [ self lengthOfPieceAt: here from: (self noteAt: here) ].
			length < 3
				ifTrue: [
						isFull := self encodeLiteral: (aByteArray at: here + 1).
						here := here + 1 ]
				ifFalse: [
						isFull := self encodeMatch: length distance: distance.
						here + 1 to: (here + length - 1 min: last) do: [ :each | self noteAt: each ].
						here := here + length ].
			isFull ifTrue: [
					blockPosition := here.
					self flushBlock.
					blockStart := here ] ].
	blockPosition := here.
	self flushBlock: true.
	encoder close.
	^ self encodedStream contents
]

{ #category : 'private' }
AvroDeflateStream >> updateCrc [
	"Avro has no checksum for deflate."

	
]
