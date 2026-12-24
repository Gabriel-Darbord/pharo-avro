"
My value is one of my symbols. I read it as a Symbol.

```
(AvroSchema fromString: '{""type"":""enum"",""name"":""Suit"",""symbols"":[""HEARTS"",""SPADES""]}') encode: #SPADES
```
"
Class {
	#name : 'AvroEnumSchema',
	#superclass : 'AvroNamedSchema',
	#instVars : [
		'symbols',
		'indexes',
		'default'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroEnumSchema class >> typeName [
	^ 'enum'
]

{ #category : 'accessing' }
AvroEnumSchema >> default [
	"The symbol that a reader takes for one that I do not have, or nil."

	^ default
]

{ #category : 'accessing' }
AvroEnumSchema >> default: aString [

	default := aString asSymbol
]

{ #category : 'accessing' }
AvroEnumSchema >> indexOfSymbol: aString [
	"Answer the position of the symbol, or 0."

	^ indexes at: aString ifAbsent: [ 0 ]
]

{ #category : 'converting' }
AvroEnumSchema >> jsonWith: aPrinter [
	^ aPrinter jsonOfEnum: self
]

{ #category : 'reading' }
AvroEnumSchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroEnumSchema >> plainRankOf: aValue in: anEncoder [

	(aValue isString and: [ (self indexOfSymbol: aValue) > 0 ]) ifFalse: [ ^ 0 ].
	^ aValue isSymbol
		  ifTrue: [ 4 ]
		  ifFalse: [ 3 ]
]

{ #category : 'reading' }
AvroEnumSchema >> readJsonFrom: aDecoder [

	^ (self readPlainFrom: aDecoder) asString
]

{ #category : 'reading' }
AvroEnumSchema >> readPlainFrom: aDecoder [

	| index |
	index := aDecoder readInt.
	^ (index between: 0 and: symbols size - 1)
		  ifTrue: [ symbols at: index + 1 ]
		  ifFalse: [
				  aDecoder fail: ('the enum has {1} symbols, and none has the index {2}' format: {
							   symbols size.
							   index }) ]
]

{ #category : 'resolving' }
AvroEnumSchema >> resolve: aWriterSchema with: aResolver [

	^ aResolver resolveEnum: aWriterSchema for: self
]

{ #category : 'reading' }
AvroEnumSchema >> skipIn: aDecoder [

	self readPlainFrom: aDecoder
]

{ #category : 'accessing' }
AvroEnumSchema >> symbols [

	^ symbols
]

{ #category : 'accessing' }
AvroEnumSchema >> symbols: anArray [

	symbols := anArray collect: [ :each | each asSymbol ].
	indexes := Dictionary new: anArray size.
	symbols withIndexDo: [ :each :index | indexes at: each put: index ]
]

{ #category : 'writing' }
AvroEnumSchema >> writePlain: aValue on: anEncoder [

	| index |
	index := aValue isString
		         ifTrue: [ self indexOfSymbol: aValue ]
		         ifFalse: [ 0 ].
	index = 0 ifTrue: [ ^ anEncoder fail: aValue isNot: 'a symbol of the enum ' , self fullName ].
	anEncoder writeLong: index - 1
]
