"
My values are integers of 64 bits with a sign, in one to ten bytes.

```
(AvroSchema fromString: '""long""') encode: SmallInteger maxVal
```
"
Class {
	#name : 'AvroLongSchema',
	#superclass : 'AvroPrimitiveSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroLongSchema class >> typeName [
	^ 'long'
]

{ #category : 'testing' }
AvroLongSchema >> accepts: aValue [

	^ aValue isInteger and: [ aValue between: -16r8000000000000000 and: 16r7FFFFFFFFFFFFFFF ]
]

{ #category : 'resolving' }
AvroLongSchema >> isPromotedTo: aReaderSchema [

	^ #( 'float' 'double' ) includes: aReaderSchema typeName
]

{ #category : 'reading' }
AvroLongSchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroLongSchema >> plainRankOf: aValue in: anEncoder [
	"An int is a better place for a number that fits in it."

	^ (self accepts: aValue)
		  ifTrue: [ 3 ]
		  ifFalse: [ 0 ]
]

{ #category : 'reading' }
AvroLongSchema >> readPlainFrom: aDecoder [

	^ aDecoder readLong
]

{ #category : 'resolving' }
AvroLongSchema >> schemaToReadAs: aReaderSchema [

	^ self class = aReaderSchema class
		  ifTrue: [ aReaderSchema ]
		  ifFalse: [
				  AvroPromotedSchema new
					  setWriter: self reader: aReaderSchema;
					  yourself ]
]

{ #category : 'reading' }
AvroLongSchema >> skipIn: aDecoder [

	aDecoder readLong
]

{ #category : 'writing' }
AvroLongSchema >> writePlain: aValue on: anEncoder [

	(self accepts: aValue) ifFalse: [ ^ anEncoder fail: aValue isNot: 'an integer of 64 bits' ].
	anEncoder writeLong: aValue
]
