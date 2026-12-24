"
My values are Dictionaries. The keys are Strings, and the elements are values of my values.

```
(AvroSchema fromString: '{""type"":""map"",""values"":""int""}') encode: { 'one' -> 1 } asDictionary
```
"
Class {
	#name : 'AvroMapSchema',
	#superclass : 'AvroSchema',
	#instVars : [
		'values'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroMapSchema class >> typeName [
	^ 'map'
]

{ #category : 'enumerating' }
AvroMapSchema >> children [

	^ { values }
]

{ #category : 'converting' }
AvroMapSchema >> jsonWith: aPrinter [
	^ aPrinter jsonOfMap: self
]

{ #category : 'resolving' }
AvroMapSchema >> matches: aWriterSchema [

	^ (super matches: aWriterSchema) and: [ values matchesOrIsUnion: aWriterSchema values ]
]

{ #category : 'reading' }
AvroMapSchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroMapSchema >> plainRankOf: aValue in: anEncoder [

	^ (aValue isDictionary and: [ aValue keys allSatisfy: [ :each | each isString ] ])
		  ifTrue: [ 4 ]
		  ifFalse: [ 0 ]
]

{ #category : 'printing' }
AvroMapSchema >> printPlace: aKey on: aStream [

	aStream
		nextPut: $[;
		print: aKey;
		nextPut: $]
]

{ #category : 'reading' }
AvroMapSchema >> readFrom: aDecoder into: aClass with: aBlock [
	"The block answers the next element. When a key comes twice, the last one counts."

	| result count entrySize |
	entrySize := 1 + values minimumSize.
	result := aClass new.
	aDecoder enter: self.
	[ (count := aDecoder readCountOfItemsOf: entrySize) > 0 ] whileTrue: [
			| end |
			end := aDecoder blockEnd.
			count timesRepeat: [
					| key |
					key := aDecoder readString.
					aDecoder place: key.
					result at: key put: aBlock value ].
			aDecoder checkBlockEnd: end ].
	aDecoder leave.
	^ result
]

{ #category : 'reading' }
AvroMapSchema >> readJsonFrom: aDecoder [

	^ self readFrom: aDecoder into: OrderedDictionary with: [ values readJsonFrom: aDecoder ]
]

{ #category : 'reading' }
AvroMapSchema >> readPlainFrom: aDecoder [

	^ self readFrom: aDecoder into: Dictionary with: [ values readFrom: aDecoder ]
]

{ #category : 'resolving' }
AvroMapSchema >> resolve: aWriterSchema with: aResolver [

	^ aResolver resolveMap: aWriterSchema for: self
]

{ #category : 'reading' }
AvroMapSchema >> skipIn: aDecoder [

	aDecoder enter: self.
	aDecoder skipBlocksOf: 1 + values minimumSize with: [
			aDecoder skipBytes: (aDecoder readSizeOf: 'the key').
			values skipIn: aDecoder ].
	aDecoder leave
]

{ #category : 'accessing' }
AvroMapSchema >> values [
	"The type of my elements. The keys are always strings."

	^ values
]

{ #category : 'accessing' }
AvroMapSchema >> values: aSchema [

	values := aSchema
]

{ #category : 'writing' }
AvroMapSchema >> write: aDictionary on: anEncoder with: aBlock [

	aDictionary ifNotEmpty: [
			anEncoder enter: self.
			anEncoder writeLong: aDictionary size.
			aDictionary keysAndValuesDo: [ :key :value |
					key isString ifFalse: [ ^ anEncoder fail: key isNot: 'a String, and all keys of a map are' ].
					anEncoder place: key.
					anEncoder writeString: key.
					aBlock value: value ].
			anEncoder leave ].
	anEncoder writeLong: 0
]

{ #category : 'writing' }
AvroMapSchema >> writeJson: aJsonValue on: anEncoder [

	aJsonValue isDictionary ifFalse: [ ^ anEncoder fail: aJsonValue isNot: 'an object' ].
	self write: aJsonValue on: anEncoder with: [ :each | anEncoder encodeJson: each as: values ]
]

{ #category : 'writing' }
AvroMapSchema >> writePlain: aValue on: anEncoder [

	aValue isDictionary ifFalse: [ ^ anEncoder fail: aValue isNot: 'a Dictionary' ].
	self write: aValue on: anEncoder with: [ :each | values write: each on: anEncoder ]
]
