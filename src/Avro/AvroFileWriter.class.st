"
I write records to a file, the object container of Avro. I collect them in a block, and write the block when it has blockSize bytes.

```
| file schema |
file := FileSystem memory / 'names.avro'.
schema := AvroSchema fromString: '""string""'.
file avroWrite: schema do: [ :writer |
	writer codecName: 'deflate'.
	writer nextPut: 'Ada'; nextPut: 'Grace' ].
file avroAppendDo: [ :writer | writer nextPut: 'Barbara' ].
file avroReadDo: [ :reader | reader upToEnd ]
```

Choose the codec and the metadata before the first record. A record that does not fit the schema signals an AvroEncodeError, and the file goes on without it.

Send me close at the end, or the last block is lost. The messages of FileReference in the example do it.
"
Class {
	#name : 'AvroFileWriter',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'schema',
		'metadata',
		'codec',
		'syncMarker',
		'encoder',
		'count',
		'blockSize',
		'isHeaderWritten'
	],
	#category : 'Avro-Files',
	#package : 'Avro',
	#tag : 'Files'
}

{ #category : 'instance creation' }
AvroFileWriter class >> appendTo: aFileReference [
	"Answer a writer that adds records at the end of a file, with the schema and the codec that it has."

	| writer |
	writer := self new.
	aFileReference binaryReadStreamDo: [ :input | writer continue: (AvroFileReader on: input) ].
	writer setStream: (aFileReference binaryWriteStream
			 setToEnd;
			 yourself).
	^ writer
]

{ #category : 'instance creation' }
AvroFileWriter class >> on: aBinaryStream schema: aSchema [
	"The stream should be at the start of a new file."

	^ self new
		  setStream: aBinaryStream schema: aSchema;
		  yourself
]

{ #category : 'accessing' }
AvroFileWriter >> blockSize [

	^ blockSize
]

{ #category : 'accessing' }
AvroFileWriter >> blockSize: anInteger [
	"Write a block when its records have this number of bytes. A larger block is packed better, and a reader needs more memory for it."

	blockSize := anInteger
]

{ #category : 'private' }
AvroFileWriter >> checkHeaderIsNotWritten [

	isHeaderWritten ifTrue: [ AvroFileError signal: 'the header of the file is written already' ]
]

{ #category : 'closing' }
AvroFileWriter >> close [
	"Write what is left, and close the stream. A file without records is a file too."

	[ self flush ] ensure: [ stream close ]
]

{ #category : 'accessing' }
AvroFileWriter >> codec [

	^ codec
]

{ #category : 'accessing' }
AvroFileWriter >> codecName: aString [
	"Signal an AvroMissingCodecError when the codec is not there."

	self checkHeaderIsNotWritten.
	codec := AvroCodec named: aString
]

{ #category : 'initialization' }
AvroFileWriter >> continue: aFileReader [
	"Take what the header of the file says. A file that does not end with a whole block would be spoiled by more records."

	aFileReader isComplete ifFalse: [
		^ AvroFileError signal: 'the file does not end with a whole block, so nothing can be added to it' ].
	schema := aFileReader schema.
	codec := aFileReader codec.
	syncMarker := aFileReader syncMarker.
	isHeaderWritten := true
]

{ #category : 'writing' }
AvroFileWriter >> flush [
	"Write the records that I have in a block of their own. Answer the position of the next block."

	isHeaderWritten ifFalse: [ self writeHeader ].
	self writeBlock.
	stream flush.
	^ stream position
]

{ #category : 'initialization' }
AvroFileWriter >> initialize [

	super initialize.
	metadata := OrderedDictionary new.
	codec := AvroNullCodec new.
	syncMarker := UUID new uuidData.
	encoder := AvroEncoder new.
	count := 0.
	blockSize := 64000.
	isHeaderWritten := false
]

{ #category : 'accessing' }
AvroFileWriter >> mapper: aMapper [
	"Write objects of the classes that the AvroMapper has. Its schema has to be the one of the file. Only what does not change the data, such as the documentation, can be different."

	(schema hasSameCanonicalFormAs: aMapper schema) ifFalse: [ ^ AvroFileError signal: 'the mapper has another schema than the file' ].
	(schema hasSameLogicalTypesAs: aMapper schema) ifFalse: [
		^ AvroFileError signal: 'the schema of the mapper has other logical types than the one of the file' ].
	schema := aMapper schema.
	encoder mapper: aMapper
]

{ #category : 'private' }
AvroFileWriter >> maximumCount [
	"Values such as null take no byte, so the size alone would never end their block."

	^ 100000
]

{ #category : 'accessing' }
AvroFileWriter >> metadataAt: aString put: aStringOrByteArray [
	"Add something to the header of the file. A String is written in UTF-8."

	self checkHeaderIsNotWritten.
	(aString beginsWith: 'avro.') ifTrue: [ ^ AvroFileError signal: 'the names that begin with "avro." belong to the format' ].
	^ metadata at: aString put: aStringOrByteArray
]

{ #category : 'writing' }
AvroFileWriter >> nextPut: aValue [
	"Add a record."

	isHeaderWritten ifFalse: [ self writeHeader ].
	encoder encode: aValue as: schema.
	count := count + 1.
	(encoder size >= blockSize or: [ count >= self maximumCount ]) ifTrue: [ self writeBlock ].
	^ aValue
]

{ #category : 'writing' }
AvroFileWriter >> nextPutAll: aCollection [

	aCollection do: [ :each | self nextPut: each ]
]

{ #category : 'accessing' }
AvroFileWriter >> schema [

	^ schema
]

{ #category : 'initialization' }
AvroFileWriter >> setStream: aBinaryStream [

	stream := aBinaryStream
]

{ #category : 'initialization' }
AvroFileWriter >> setStream: aBinaryStream schema: aSchema [

	stream := aBinaryStream.
	schema := aSchema
]

{ #category : 'accessing' }
AvroFileWriter >> syncMarker [

	^ syncMarker
]

{ #category : 'accessing' }
AvroFileWriter >> syncMarker: aByteArray [
	"The sixteen bytes that end each block. I choose them at random, which is right for all but a test."

	self checkHeaderIsNotWritten.
	syncMarker := aByteArray
]

{ #category : 'private' }
AvroFileWriter >> writeBlock [

	| data sizes |
	count = 0 ifTrue: [ ^ self ].
	data := codec pack: encoder contents.
	sizes := AvroEncoder new.
	sizes writeLong: count.
	sizes writeLong: data size.
	stream
		nextPutAll: sizes contents;
		nextPutAll: data;
		nextPutAll: syncMarker.
	encoder reset.
	count := 0
]

{ #category : 'private' }
AvroFileWriter >> writeHeader [

	| header all |
	all := OrderedDictionary new.
	all at: 'avro.schema' put: schema jsonString.
	all at: 'avro.codec' put: codec name.
	all addAll: metadata.
	header := AvroEncoder new.
	header writeFixed: AvroFileReader magic.
	header writeLong: all size.
	all keysAndValuesDo: [ :key :value |
			header writeString: key.
			value isString
				ifTrue: [ header writeString: value ]
				ifFalse: [ header writeBytes: value ] ].
	header writeLong: 0.
	header writeFixed: syncMarker.
	stream nextPutAll: header contents.
	isHeaderWritten := true
]
