"
I read the records of a file, the object container of Avro. I hold one block of it at a time, so the file can be larger than the memory.

```
| file |
file := FileSystem memory / 'numbers.avro'.
file avroWrite: (AvroSchema fromString: '""int""') do: [ :writer | writer nextPutAll: #( 1 2 3 ) ].
file avroReadDo: [ :reader | reader upToEnd ]
```

The file has the schema of its records. With readerSchema: I answer them as records of another schema.

A file is made of blocks, and each one ends with the same sixteen bytes. So a reader can start anywhere: goToBlockAfter: finds the first block that begins after a position. recordsFrom:to:do: reads the blocks that begin in a part of the file. When some readers share out a file in parts that touch each other, each block is read exactly once.

A file may come from a stranger. I refuse a block that has more than maximumBlockSize bytes, packed or not. This is 64 megabytes at first.
"
Class {
	#name : 'AvroFileReader',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'metadata',
		'syncMarker',
		'codec',
		'schema',
		'decoder',
		'firstBlock',
		'remaining',
		'recordNumber',
		'maximumBlockSize',
		'decodingSchema'
	],
	#category : 'Avro-Files',
	#package : 'Avro',
	#tag : 'Files'
}

{ #category : 'accessing' }
AvroFileReader class >> magic [
	"The first bytes of a file: Obj, and the version of the format."

	^ #[ 79 98 106 1 ]
]

{ #category : 'instance creation' }
AvroFileReader class >> on: aBinaryStream [
	"Read the header of the file, and be ready for its records."

	^ self new
		  setStream: aBinaryStream;
		  yourself
]

{ #category : 'reading' }
AvroFileReader >> atEnd [
	"Say whether there is no record left. I read the next block when the current one is over."

	[
		remaining > 0 ifTrue: [ ^ false ].
		self readBlock ] whileTrue.
	^ true
]

{ #category : 'closing' }
AvroFileReader >> close [

	stream close
]

{ #category : 'accessing' }
AvroFileReader >> codec [
	"I look for the codec when the first block needs it. The schema of a file can be read without its codec."

	^ codec ifNil: [ codec := AvroCodec named: self codecName ]
]

{ #category : 'accessing' }
AvroFileReader >> codecName [

	^ (self metadataAt: 'avro.codec') ifNil: [ 'null' ]
]

{ #category : 'private - blocks' }
AvroFileReader >> countRecords: aCount [

	recordNumber ifNotNil: [ recordNumber := recordNumber + aCount ]
]

{ #category : 'accessing' }
AvroFileReader >> decoder [
	"What reads the values. Its settings hold for all records."

	^ decoder
]

{ #category : 'enumerating' }
AvroFileReader >> do: aBlock [
	"Evaluate the block with each record that is left."

	[ self atEnd ] whileFalse: [ aBlock value: self next ]
]

{ #category : 'error handling' }
AvroFileReader >> fail: aReason [

	remaining := 0.
	^ AvroFileError signal: aReason
]

{ #category : 'error handling' }
AvroFileReader >> failShort: aDescription [

	^ self fail: ('the file ends inside {1}' format: { aDescription })
]

{ #category : 'private - blocks' }
AvroFileReader >> findMarker [
	"Go behind the next marker, or to the end. I look at some thousand bytes at a time, and keep the last ones: a marker may begin there."

	| chunk size position |
	chunk := ByteArray new: 65536.
	position := stream position.
	[ (size := stream readInto: chunk startingAt: 1 count: chunk size) >= 16 ] whileTrue: [
			(self indexOfMarkerIn: chunk upTo: size) ifNotNil: [ :index | ^ stream position: position + index + 15 ].
			position := position + size - 15.
			stream position: position ].
	stream position: stream size
]

{ #category : 'positions' }
AvroFileReader >> goToBlockAfter: aPosition [
	"Go to the first block that begins after the position in the file, which can be anywhere. I look for the marker that ends the block before. Without such a block I am at the end."

	aPosition + syncMarker size <= firstBlock ifTrue: [ ^ self goToStart ].
	remaining := 0.
	recordNumber := nil.
	stream position: (aPosition min: stream size).
	self findMarker
]

{ #category : 'positions' }
AvroFileReader >> goToStart [
	"Go to the first record of the file."

	stream position: firstBlock.
	remaining := 0.
	recordNumber := 0
]

{ #category : 'private - blocks' }
AvroFileReader >> indexOfMarkerIn: aByteArray upTo: aSize [
	"Answer nil when the marker is not there."

	| first index last |
	first := syncMarker first.
	last := aSize - 15.
	index := 0.
	[ (index := aByteArray indexOf: first startingAt: index + 1) between: 1 and: last ] whileTrue: [
		((2 to: 16) allSatisfy: [ :offset | (aByteArray at: index + offset - 1) = (syncMarker at: offset) ]) ifTrue: [ ^ index ] ].
	^ nil
]

{ #category : 'initialization' }
AvroFileReader >> initialize [

	super initialize.
	maximumBlockSize := 16r4000000.
	decoder := AvroDecoder new.
	remaining := 0.
	recordNumber := 0
]

{ #category : 'positions' }
AvroFileReader >> isComplete [
	"Say whether the file has only whole blocks, as it does when its writer was closed. The last bytes alone do not tell: a record can have the marker in it. I read the sizes of all blocks, and I go back to where I was."

	| position left |
	position := stream position.
	left := remaining.
	^ [
		  self recordCount.
		  true ]
		  on: AvroFileError
		  do: [
				  stream position: position.
				  remaining := left.
				  false ]
]

{ #category : 'accessing' }
AvroFileReader >> mapper: aMapper [
	"Answer the records from now on as objects of the classes that the AvroMapper has. They are read with its schema."

	self readerSchema: aMapper schema.
	decoder mapper: aMapper
]

{ #category : 'accessing' }
AvroFileReader >> maximumBlockSize [

	^ maximumBlockSize
]

{ #category : 'accessing' }
AvroFileReader >> maximumBlockSize: anInteger [
	"How many bytes a block can have, packed or not. It is 64 megabytes at first."

	maximumBlockSize := anInteger
]

{ #category : 'accessing' }
AvroFileReader >> metadata [
	"The names in the header of the file and their values, which are bytes. A program can add what it likes; the names that begin with 'avro.' are those of the format."

	^ metadata
]

{ #category : 'accessing' }
AvroFileReader >> metadataAt: aString [
	"Answer the value as a text, or nil when there is none or when it is no text."

	^ metadata at: aString ifPresent: [ :bytes | AvroUtf8 decode: bytes from: 1 to: bytes size ]
]

{ #category : 'reading' }
AvroFileReader >> next [
	"Answer the next record, or nil at the end. After an error I go on with the next block."

	| record |
	self atEnd ifTrue: [ ^ nil ].
	remaining := remaining - 1.
	recordNumber ifNotNil: [ recordNumber := recordNumber + 1 ].
	record := [ decoder decode: decodingSchema ]
		          on: AvroDecodeError
		          do: [ :error |
				          remaining := 0.
				          error place: (self placeOfRecordWith: error place).
				          error pass ].
	(remaining = 0 and: [ decoder atEnd not ]) ifTrue: [
		^ self fail: ('a block has {1} bytes after its last record' format: { decoder remaining }) ].
	^ record
]

{ #category : 'error handling' }
AvroFileReader >> placeOfRecordWith: aPlace [
	"The number of the record is not known after a jump."

	| record |
	recordNumber ifNil: [ ^ aPlace ].
	record := 'record {1}' format: { recordNumber }.
	^ aPlace isEmptyOrNil
		  ifTrue: [ record ]
		  ifFalse: [
				  '{1}, {2}' format: {
						  record.
						  aPlace } ]
]

{ #category : 'private - blocks' }
AvroFileReader >> readBlock [
	"Read and unpack the next block. Say whether there was one."

	| count data |
	stream atEnd ifTrue: [ ^ false ].
	count := self readCountOfBlock.
	data := self readBytes: self readLong of: 'a block'.
	self readMarker.
	decoder on: (self codec unpack: data maximumSize: maximumBlockSize).
	decoder checkCount: count of: schema minimumSize.
	(count = 0 and: [ decoder atEnd not ]) ifTrue: [ ^ self fail: 'a block without records has data' ].
	remaining := count.
	^ true
]

{ #category : 'private - bytes' }
AvroFileReader >> readBytes: aSize of: aDescription [
	"The size may be wrong, so I make room only for bytes that came."

	| bytes count |
	aSize < 0 ifTrue: [ ^ self fail: ('{1} has a negative size' format: { aDescription }) ].
	aSize > maximumBlockSize ifTrue: [
			^ self fail: ('{1} should have {2} bytes, and only {3} are allowed' format: {
						   aDescription.
						   aSize.
						   maximumBlockSize }) ].
	bytes := ByteArray new: (aSize min: 16r100000).
	count := 0.
	[ count < aSize ] whileTrue: [
			| read |
			count = bytes size ifTrue: [ bytes := bytes grownBy: (count min: aSize - count) ].
			read := stream readInto: bytes startingAt: count + 1 count: bytes size - count.
			read = 0 ifTrue: [ ^ self failShort: aDescription ].
			count := count + read ].
	^ bytes
]

{ #category : 'private - blocks' }
AvroFileReader >> readCountOfBlock [

	| count |
	count := self readLong.
	^ count < 0
		  ifTrue: [ self fail: 'a block has a negative number of records' ]
		  ifFalse: [ count ]
]

{ #category : 'private - header' }
AvroFileReader >> readHeader [

	| signature |
	signature := self readBytes: 4 of: 'the header'.
	signature = self class magic ifFalse: [ ^ self fail: 'this is no Avro file: it does not begin with "Obj" and the version 1' ].
	self readMetadata.
	syncMarker := self readBytes: 16 of: 'the header'.
	firstBlock := stream position.
	self readSchema
]

{ #category : 'private - bytes' }
AvroFileReader >> readLong [

	| value shift byte |
	value := shift := 0.
	[
		byte := stream next ifNil: [ ^ self failShort: 'a number' ].
		value := value + ((byte bitAnd: 127) bitShift: shift).
		shift := shift + 7.
		byte < 128 ] whileFalse: [ shift = 70 ifTrue: [ ^ self fail: 'a number has more than 10 bytes' ] ].
	value > 16rFFFFFFFFFFFFFFFF ifTrue: [ ^ self fail: 'a number has more than 64 bits' ].
	^ (value bitAnd: 1) = 0
		  ifTrue: [ value bitShift: -1 ]
		  ifFalse: [ -1 - (value bitShift: -1) ]
]

{ #category : 'private - blocks' }
AvroFileReader >> readMarker [

	(self readBytes: 16 of: 'a block') = syncMarker ifFalse: [ self fail: 'a block does not end with the marker of the file' ]
]

{ #category : 'private - header' }
AvroFileReader >> readMetadata [

	| count |
	metadata := OrderedDictionary new.
	[ (count := self readLong) = 0 ] whileFalse: [
			count < 0 ifTrue: [
					count := count negated.
					self readLong ].
			count timesRepeat: [
					| key |
					key := self readBytes: self readLong of: 'the header'.
					key := (AvroUtf8 decode: key from: 1 to: key size) ifNil: [ ^ self fail: 'a name in the header is not UTF-8' ].
					metadata at: key put: (self readBytes: self readLong of: 'the header') ] ]
]

{ #category : 'private - header' }
AvroFileReader >> readSchema [
	"Other programs are less strict about names and defaults, and their files can be read all the same."

	| text |
	text := (self metadataAt: 'avro.schema') ifNil: [ ^ self fail: 'the header has no schema' ].
	schema := AvroSchemaParser new
		          beLenient;
		          parseString: text.
	decodingSchema := schema
]

{ #category : 'accessing' }
AvroFileReader >> readerSchema: aSchema [
	"Answer the records from now on as values of this schema. Signal an AvroResolutionError when it cannot read the records of the file."

	decodingSchema := aSchema readerOf: schema
]

{ #category : 'reading' }
AvroFileReader >> recordCount [
	"Answer the number of records in the whole file. I read only the sizes of the blocks, and I go back to where I was."

	| position count |
	position := stream position.
	stream position: firstBlock.
	count := 0.
	[ stream atEnd ] whileFalse: [
			| blockCount |
			blockCount := self readCountOfBlock.
			self skipDataOfBlock.
			count := count + blockCount ].
	stream position: position.
	^ count
]

{ #category : 'positions' }
AvroFileReader >> recordsFrom: start to: end do: aBlock [
	"Evaluate the block with the records of a part of the file. A block of the file belongs to the part that has the first byte of the marker before it."

	self goToBlockAfter: start.
	[ stream atEnd not and: [ stream position < (end + syncMarker size) ] ] whileTrue: [
			self readBlock.
			[ remaining > 0 ] whileTrue: [ aBlock value: self next ] ]
]

{ #category : 'accessing' }
AvroFileReader >> schema [
	"The schema that the records were written with."

	^ schema
]

{ #category : 'initialization' }
AvroFileReader >> setStream: aBinaryStream [

	stream := aBinaryStream.
	self readHeader
]

{ #category : 'reading' }
AvroFileReader >> skip: aCount [
	"Go over some records. A block that is skipped as a whole is not unpacked."

	| left |
	left := aCount.
	[ left > 0 ] whileTrue: [
			remaining = 0
				ifTrue: [ left := self skipBlocksUpTo: left ]
				ifFalse: [
						remaining := remaining - 1.
						self countRecords: 1.
						decoder skip: schema.
						left := left - 1 ] ]
]

{ #category : 'private - blocks' }
AvroFileReader >> skipBlocksUpTo: aCount [
	"Skip whole blocks, and open the one in which the count ends. Answer how many records are still to be skipped."

	| left |
	left := aCount.
	[ stream atEnd ] whileFalse: [
			| position count |
			position := stream position.
			count := self readCountOfBlock.
			count > left ifTrue: [
					stream position: position.
					self readBlock.
					^ left ].
			self skipDataOfBlock.
			self countRecords: count.
			left := left - count ].
	^ 0
]

{ #category : 'private - blocks' }
AvroFileReader >> skipDataOfBlock [

	| size |
	size := self readLong.
	size < 0 ifTrue: [ ^ self fail: 'a block has a negative size' ].
	size > (stream size - stream position) ifTrue: [ ^ self failShort: 'a block' ].
	stream skip: size.
	self readMarker
]

{ #category : 'accessing' }
AvroFileReader >> syncMarker [
	"The sixteen bytes that end the header and each block."

	^ syncMarker
]

{ #category : 'reading' }
AvroFileReader >> upToEnd [
	"Answer the records that are left. They are all in memory then."

	^ Array streamContents: [ :result | self do: [ :each | result nextPut: each ] ]
]
