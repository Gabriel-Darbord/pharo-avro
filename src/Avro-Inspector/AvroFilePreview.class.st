"
I hold what the inspector shows of an Avro file: its schema, its metadata and its first 200 records. When the file is damaged I hold the records before the damage, and the error.

```
| file |
file := FileSystem memory / 'numbers.avro'.
file avroWrite: (AvroSchema fromString: '""int""') do: [ :writer | writer nextPutAll: #( 1 2 3 ) ].
(AvroFilePreview on: file) summary
```
"
Class {
	#name : 'AvroFilePreview',
	#superclass : 'Object',
	#instVars : [
		'records',
		'schema',
		'metadata',
		'codecName',
		'isWhole',
		'problem'
	],
	#category : 'Avro-Inspector',
	#package : 'Avro-Inspector'
}

{ #category : 'accessing' }
AvroFilePreview class >> maximumCount [

	^ 200
]

{ #category : 'instance creation' }
AvroFilePreview class >> on: aFileReference [

	^ aFileReference avroReadDo: [ :reader |
			  self new
				  readFrom: reader;
				  yourself ]
]

{ #category : 'accessing' }
AvroFilePreview >> columns [
	"Pairs of a title and a block that answers the text of a record. Other values than records have one column."

	schema isRecord ifFalse: [ ^ { ('Value' -> [ :each | self textOf: each ]) } ].
	^ schema fieldNames collect: [ :name | name -> [ :each | self textOf: (each at: name) ] ]
]

{ #category : 'accessing' }
AvroFilePreview >> metadata [

	^ metadata
]

{ #category : 'accessing' }
AvroFilePreview >> metadataRows [
	"Pairs of a name and a text. Values are bytes, and most of them are text."

	^ metadata associations collect: [ :each |
			  each key -> ([ each value utf8Decoded ]
				   on: ZnCharacterEncodingError
				   do: [ each value hex ]) ]
]

{ #category : 'accessing' }
AvroFilePreview >> problem [
	"The text of the error that ended the reading, or nil."

	^ problem
]

{ #category : 'initialization' }
AvroFilePreview >> readFrom: aReader [
	"A codec that is not there leaves the schema and the metadata to show."

	schema := aReader schema.
	metadata := aReader metadata.
	codecName := aReader codecName.
	records := OrderedCollection new.
	[
		[ records size = self class maximumCount or: [ aReader atEnd ] ] whileFalse: [ records add: aReader next ].
		isWhole := aReader atEnd ]
		on: AvroError
		do: [ :error |
				isWhole := false.
				problem := error messageText ]
]

{ #category : 'accessing' }
AvroFilePreview >> records [

	^ records
]

{ #category : 'accessing' }
AvroFilePreview >> schema [

	^ schema
]

{ #category : 'accessing' }
AvroFilePreview >> summary [

	problem ifNotNil: [
			^ '{1} records, and then an error: {2}' format: {
					  records size.
					  problem } ].
	^ (isWhole
		   ifTrue: [ 'all {1} records, packed with {2}' ]
		   ifFalse: [ 'the first {1} records, packed with {2}' ]) format: {
			  records size.
			  codecName }
]

{ #category : 'private' }
AvroFilePreview >> textOf: aValue [

	^ aValue isString
		  ifTrue: [ aValue ]
		  ifFalse: [ aValue printString ]
]
