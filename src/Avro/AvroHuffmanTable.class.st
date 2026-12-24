"
I am the codes of one alphabet of a deflate block. I am made from the length of the code of each symbol.

- entries: for each ten bits, the symbol * 16 + the length of its code, or 0 when the code is longer
- counts and symbols: how many codes have each length, and the symbols in the order of their codes

```
(AvroHuffmanTable lengths: #( 1 2 2 )) entries first: 4
```
"
Class {
	#name : 'AvroHuffmanTable',
	#superclass : 'Object',
	#instVars : [
		'entries',
		'counts',
		'symbols'
	],
	#category : 'Avro-Files',
	#package : 'Avro',
	#tag : 'Files'
}

{ #category : 'accessing' }
AvroHuffmanTable class >> indexSize [
	"The number of bits that index the entries."

	^ 10
]

{ #category : 'instance creation' }
AvroHuffmanTable class >> lengths: anArray [
	"Answer nil when no set of codes has these lengths."

	| table |
	table := self new.
	^ (table setLengths: anArray) ifTrue: [ table ]
]

{ #category : 'accessing' }
AvroHuffmanTable >> entries [

	^ entries
]

{ #category : 'accessing' }
AvroHuffmanTable >> entryFor: bits [
	"Answer the symbol * 16 + the length of the code that the bits begin with, or 0 when there is none. This is the way of the RFC, a bit at a time."

	| code first index rest |
	code := first := 0.
	index := 1.
	rest := bits.
	1 to: 15 do: [ :length |
			| count |
			code := code + (rest bitAnd: 1).
			rest := rest bitShift: -1.
			count := counts at: length + 1.
			code - count < first ifTrue: [ ^ ((symbols at: index + (code - first)) bitShift: 4) + length ].
			index := index + count.
			first := first + count bitShift: 1.
			code := code bitShift: 1 ].
	^ 0
]

{ #category : 'initialization' }
AvroHuffmanTable >> fillEntries [
	"The codes of one length follow each other. In the data the first bit of a code is the lowest one, so I turn each code around."

	| indexSize code next |
	indexSize := self class indexSize.
	entries := Array new: (1 bitShift: indexSize) withAll: 0.
	code := 0.
	next := 1.
	1 to: indexSize do: [ :length |
			(counts at: length + 1) timesRepeat: [
					(self reverse: code size: length) + 1 to: entries size by: (1 bitShift: length) do: [ :index |
					entries at: index put: ((symbols at: next) bitShift: 4) + length ].
					next := next + 1.
					code := code + 1 ].
			code := code bitShift: 1 ]
]

{ #category : 'private' }
AvroHuffmanTable >> reverse: aCode size: aSize [

	| result rest |
	result := 0.
	rest := aCode.
	aSize timesRepeat: [
			result := (result bitShift: 1) + (rest bitAnd: 1).
			rest := rest bitShift: -1 ].
	^ result
]

{ #category : 'initialization' }
AvroHuffmanTable >> setLengths: anArray [
	"Say whether the codes exist: there are not more of them than their lengths allow. A set that leaves some codes out is accepted, and such a code is an error when the data has it."

	| left |
	counts := Array new: 16 withAll: 0.
	anArray do: [ :each | counts at: each + 1 put: (counts at: each + 1) + 1 ].
	counts at: 1 put: 0.
	left := 1.
	2 to: 16 do: [ :index |
			left := left * 2 - (counts at: index).
			left < 0 ifTrue: [ ^ false ] ].
	self sortSymbolsOf: anArray.
	self fillEntries.
	^ true
]

{ #category : 'initialization' }
AvroHuffmanTable >> sortSymbolsOf: anArray [

	| offsets |
	offsets := Array new: 17 withAll: 1.
	2 to: 16 do: [ :index | offsets at: index + 1 put: (offsets at: index) + (counts at: index) ].
	symbols := Array new: offsets last - 1.
	anArray withIndexDo: [ :length :index |
			length > 0 ifTrue: [
					| offset |
					offset := offsets at: length + 1.
					symbols at: offset put: index - 1.
					offsets at: length + 1 put: offset + 1 ] ]
]
