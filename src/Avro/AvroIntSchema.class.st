"
My values are integers of 32 bits with a sign, in one to five bytes.

```
(AvroSchema fromString: '""int""') encode: -65
```
"
Class {
	#name : 'AvroIntSchema',
	#superclass : 'AvroPrimitiveSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroIntSchema class >> typeName [
	^ 'int'
]

{ #category : 'testing' }
AvroIntSchema >> accepts: aValue [

	^ aValue isInteger and: [ aValue between: -16r80000000 and: 16r7FFFFFFF ]
]

{ #category : 'resolving' }
AvroIntSchema >> isPromotedTo: aReaderSchema [

	^ #( 'long' 'float' 'double' ) includes: aReaderSchema typeName
]

{ #category : 'reading' }
AvroIntSchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroIntSchema >> plainRankOf: aValue in: anEncoder [

	^ (self accepts: aValue)
		  ifTrue: [ 4 ]
		  ifFalse: [ 0 ]
]

{ #category : 'reading' }
AvroIntSchema >> readPlainFrom: aDecoder [

	^ aDecoder readInt
]

{ #category : 'resolving' }
AvroIntSchema >> schemaToReadAs: aReaderSchema [

	^ (#( 'float' 'double' ) includes: aReaderSchema typeName)
		  ifTrue: [
				  AvroPromotedSchema new
					  setWriter: self reader: aReaderSchema;
					  yourself ]
		  ifFalse: [ aReaderSchema ]
]

{ #category : 'reading' }
AvroIntSchema >> skipIn: aDecoder [

	aDecoder readInt
]

{ #category : 'writing' }
AvroIntSchema >> writePlain: aValue on: anEncoder [

	(self accepts: aValue) ifFalse: [ ^ anEncoder fail: aValue isNot: 'an integer of 32 bits' ].
	anEncoder writeLong: aValue
]
