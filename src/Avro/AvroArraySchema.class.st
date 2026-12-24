"
My values are Arrays whose elements are values of my items.

```
(AvroSchema fromString: '{""type"":""array"",""items"":""int""}') encode: #( 1 2 3 )
```
"
Class {
	#name : 'AvroArraySchema',
	#superclass : 'AvroSchema',
	#instVars : [
		'items'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroArraySchema class >> typeName [
	^ 'array'
]

{ #category : 'testing' }
AvroArraySchema >> accepts: aValue [
	"Strings and bytes are ordered collections too, but they are other types."

	^ aValue isCollection and: [ aValue isSequenceable and: [ (aValue isString or: [ aValue isKindOf: ByteArray ]) not ] ]
]

{ #category : 'enumerating' }
AvroArraySchema >> children [

	^ { items }
]

{ #category : 'private' }
AvroArraySchema >> grow: anArray for: aSize [
	"Answer a copy with room for more elements. It is at most twice as large. It grows by a quarter at least, because the elements can come in many small blocks."

	| size |
	size := anArray size.
	^ anArray grownBy: ((aSize - size max: size // 4) min: size)
]

{ #category : 'accessing' }
AvroArraySchema >> items [
	"The type of my elements."

	^ items
]

{ #category : 'accessing' }
AvroArraySchema >> items: aSchema [

	items := aSchema
]

{ #category : 'converting' }
AvroArraySchema >> jsonWith: aPrinter [
	^ aPrinter jsonOfArray: self
]

{ #category : 'resolving' }
AvroArraySchema >> matches: aWriterSchema [

	^ (super matches: aWriterSchema) and: [ items matchesOrIsUnion: aWriterSchema items ]
]

{ #category : 'reading' }
AvroArraySchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroArraySchema >> plainRankOf: aValue in: anEncoder [

	^ (self accepts: aValue)
		  ifTrue: [ 4 ]
		  ifFalse: [ 0 ]
]

{ #category : 'printing' }
AvroArraySchema >> printPlace: anIndex on: aStream [

	aStream
		nextPut: $[;
		print: anIndex;
		nextPut: $]
]

{ #category : 'reading' }
AvroArraySchema >> readFrom: aDecoder with: aBlock [
	"The block answers the next element. Arrays inside each other can all claim the same bytes, so I make room for a few elements first, and for more when those are there."

	| result size count itemSize |
	itemSize := items minimumSize.
	count := aDecoder readCountOfItemsOf: itemSize.
	count = 0 ifTrue: [ ^ #(  ) ].
	aDecoder enter: self.
	result := Array new: (count min: 64).
	size := 0.
	[ count > 0 ] whileTrue: [
			| end first |
			end := aDecoder blockEnd.
			first := size + 1.
			size := size + count.
			first to: size do: [ :index |
					index > result size ifTrue: [ result := self grow: result for: size ].
					aDecoder place: index.
					result at: index put: aBlock value ].
			aDecoder checkBlockEnd: end.
			count := aDecoder readCountOfItemsOf: itemSize ].
	aDecoder leave.
	^ size = result size
		  ifTrue: [ result ]
		  ifFalse: [ result first: size ]
]

{ #category : 'reading' }
AvroArraySchema >> readJsonFrom: aDecoder [

	^ self readFrom: aDecoder with: [ items readJsonFrom: aDecoder ]
]

{ #category : 'reading' }
AvroArraySchema >> readPlainFrom: aDecoder [

	^ self readFrom: aDecoder with: [ items readFrom: aDecoder ]
]

{ #category : 'resolving' }
AvroArraySchema >> resolve: aWriterSchema with: aResolver [

	^ aResolver resolveArray: aWriterSchema for: self
]

{ #category : 'reading' }
AvroArraySchema >> skipIn: aDecoder [

	aDecoder enter: self.
	aDecoder skipBlocksOf: items minimumSize with: [ items skipIn: aDecoder ].
	aDecoder leave
]

{ #category : 'writing' }
AvroArraySchema >> write: aCollection on: anEncoder with: aBlock [

	aCollection ifNotEmpty: [
			anEncoder enter: self.
			anEncoder writeLong: aCollection size.
			aCollection withIndexDo: [ :each :index |
					anEncoder place: index.
					aBlock value: each ].
			anEncoder leave ].
	anEncoder writeLong: 0
]

{ #category : 'writing' }
AvroArraySchema >> writeJson: aJsonValue on: anEncoder [

	aJsonValue isArray ifFalse: [ ^ anEncoder fail: aJsonValue isNot: 'an array' ].
	self write: aJsonValue on: anEncoder with: [ :each | anEncoder encodeJson: each as: items ]
]

{ #category : 'writing' }
AvroArraySchema >> writePlain: aValue on: anEncoder [

	(self accepts: aValue) ifFalse: [ ^ anEncoder fail: aValue isNot: 'an ordered collection' ].
	self write: aValue on: anEncoder with: [ :each | items write: each on: anEncoder ]
]
