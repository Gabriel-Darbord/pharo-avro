"
I test files: the shared ones of Avro, those that I write in a file system in memory, and damaged ones.
"
Class {
	#name : 'AvroFileTest',
	#superclass : 'TestCase',
	#instVars : [
		'file'
	],
	#category : 'Avro-Tests-Files',
	#package : 'Avro-Tests',
	#tag : 'Files'
}

{ #category : 'helpers' }
AvroFileTest >> errorOf: aByteArray [
	"What reading these bytes as a file says."

	^ [
		  (AvroFileReader on: aByteArray readStream) upToEnd.
		  nil ]
		  on: AvroError
		  do: [ :error | error messageText ]
]

{ #category : 'helpers' }
AvroFileTest >> recordsOf: aPath [

	^ (AvroRepository fileAt: aPath) avroReadDo: [ :reader | reader upToEnd ]
]

{ #category : 'running' }
AvroFileTest >> setUp [

	super setUp.
	file := FileSystem memory / 'test.avro'
]

{ #category : 'tests - appending' }
AvroFileTest >> testAppend [

	| marker |
	#( 'null' 'deflate' ) do: [ :codec |
			self writeNumbers: 20 codec: codec.
			marker := file avroReadDo: [ :reader | reader syncMarker ].
			file avroAppendDo: [ :writer | writer nextPutAll: (21 to: 50) ].
			file avroReadDo: [ :reader |
					self assert: reader syncMarker equals: marker.
					self assert: reader codecName equals: codec.
					self assert: reader upToEnd equals: (1 to: 50) asArray ] ]
]

{ #category : 'tests - appending' }
AvroFileTest >> testAppendAfterMarkerInARecord [
	"The last record ends with the marker of the file, and the end of its block is missing."

	| bytes marker |
	marker := (1 to: 16) asByteArray.
	file avroWrite: (AvroSchema fromString: '"bytes"') do: [ :writer |
			writer
				syncMarker: marker;
				nextPut: marker ].
	bytes := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	file ensureDelete.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: (bytes allButLast: 16) ].
	self assert: (bytes allButLast: 16) , marker equals: bytes.
	self assert: ((bytes allButLast: 16) last: 16) equals: marker.
	self should: [ file avroAppendDo: [ :writer | writer nextPut: marker ] ] raise: AvroFileError
]

{ #category : 'tests - appending' }
AvroFileTest >> testAppendNothing [

	| before |
	self writeNumbers: 20 codec: 'null'.
	before := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	file avroAppendDo: [ :writer |  ].
	self assert: (file binaryReadStreamDo: [ :stream | stream upToEnd ]) equals: before
]

{ #category : 'tests - appending' }
AvroFileTest >> testAppendToDamagedFile [
	"The records after half a block would be lost."

	self writeNumbers: 20 codec: 'null'.
	file binaryWriteStreamDo: [ :stream |
			stream setToEnd.
			stream nextPutAll: #[ 2 3 ] ].
	self should: [ file avroAppendDo: [ :writer | writer nextPut: 1 ] ] raise: AvroFileError
]

{ #category : 'tests - appending' }
AvroFileTest >> testAppendWithMapperOfOtherLogicalTypes [
	"The canonical form has no logical types. The numbers in the file would get another unit."

	| texts moment |
	texts := #( 'timestamp-micros' 'timestamp-millis' 'timestamp-micros","doc":"When' ) collect: [ :each |
		         '\{"type":"long","logicalType":"{1}"\}' format: { each } ].
	moment := DateAndTime
		          year: 2026
		          month: 1
		          day: 31
		          hour: 12
		          minute: 30
		          second: 5
		          offset: 0 hours.
	file avroWrite: (AvroSchema fromString: texts first) do: [ :writer | writer nextPut: moment ].
	self
		should: [ file avroAppendDo: [ :writer | writer mapper: (AvroMapper on: (AvroSchema fromString: texts second)) ] ]
		raise: AvroFileError
		whoseDescriptionIncludes: 'logical types'
		description: 'the error does not name the logical types'.
	self
		should: [ file avroAppendDo: [ :writer | writer mapper: (AvroMapper on: (AvroSchema fromString: '"long"')) ] ]
		raise: AvroFileError.
	file avroAppendDo: [ :writer |
			writer
				mapper: (AvroMapper on: (AvroSchema fromString: texts third));
				nextPut: moment ].
	self assert: (file avroReadDo: [ :reader | reader upToEnd ]) equals: {
			moment.
			moment }
]

{ #category : 'tests - damaged files' }
AvroFileTest >> testDamagedFiles [
	"A changed, a missing or an added byte gives a value or an error of mine."

	| random |
	random := Random seed: 62.
	#( #( 'avro-1.12.2' 'weather.avro' ) #( 'avro-main' 'weather-deflate.avro' ) ) do: [ :path |
			| original |
			original := AvroRepository dataAt: path.
			300 timesRepeat: [ self errorOf: (AvroRepository damage: original with: random) ] ]
]

{ #category : 'tests - shared files' }
AvroFileTest >> testDataBesideSchemas [

	#( 'simple' 'withUnion' ) do: [ :each |
			| schema |
			schema := AvroSchema fromString: (AvroRepository textAt: {
						           'avro-1.12.2'.
						           'schemas'.
						           each.
						           'schema.json' }).
			(AvroRepository fileAt: {
					 'avro-1.12.2'.
					 'schemas'.
					 each.
					 'data.avro' }) avroReadDo: [ :reader |
					| records |
					self assert: reader schema canonicalForm equals: schema canonicalForm.
					records := reader upToEnd.
					self assert: records size equals: 3.
					self assert: (records collect: [ :record | schema decode: (schema encode: record) ]) equals: records ] ]
]

{ #category : 'tests - damaged files' }
AvroFileTest >> testErrorNamesTheRecord [
	"The file ends with one block of three records, one block of one, and their markers."

	| schema bytes reader |
	schema := AvroSchema fromString: '{"type":"record","name":"User","fields":[{"name":"active","type":"boolean"}]}'.
	file avroWrite: schema do: [ :writer |
			3 timesRepeat: [ writer nextPut: { ('active' -> true) } asDictionary ].
			writer flush.
			writer nextPut: { ('active' -> false) } asDictionary ].
	bytes := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	bytes at: bytes size - 36 put: 9.
	reader := AvroFileReader on: bytes readStream.
	self assert: (reader next at: 'active').
	self
		should: [ reader next ]
		raise: AvroDecodeError
		withExceptionDo: [ :error | self assert: error place equals: 'record 2, active' ].
	self deny: (reader next at: 'active').
	self assert: reader atEnd
]

{ #category : 'tests - damaged files' }
AvroFileTest >> testEveryTruncationIsAnError [
	"Only at the end of a block can a file be cut without anybody seeing it."

	| bytes ends |
	self writeNumbers: 30 codec: 'null'.
	bytes := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	ends := file avroReadDo: [ :reader |
			        (1 to: bytes size - 15)
				        select: [ :index | (bytes copyFrom: index to: index + 15) = reader syncMarker ]
				        thenCollect: [ :index | index + 15 ] ].
	0 to: bytes size do: [ :size | self assert: (self errorOf: (bytes first: size)) isNil equals: (ends includes: size) ]
]

{ #category : 'tests - positions' }
AvroFileTest >> testGoToBlockAfter [
	"From each position in the file the records that come are the last ones, without a gap."

	self writeNumbers: 100 codec: 'null'.
	file avroReadDo: [ :reader |
			| previous |
			previous := 100.
			0 to: file size do: [ :position |
					| records |
					reader goToBlockAfter: position.
					records := reader upToEnd.
					self assert: records equals: (101 - records size to: 100) asArray.
					self assert: records size <= previous.
					previous := records size ].
			self assert: previous equals: 0 ]
]

{ #category : 'tests - reading' }
AvroFileTest >> testHintsOfCodecs [
	"The text for each codec of the specification names the group that has it."

	self assert: ((AvroCodec hintFor: 'zstandard') includesSubstring: '"Zstandard"').
	#( 'snappy' 'bzip2' 'xz' ) do: [ :each | self assert: ((AvroCodec hintFor: each) includesSubstring: '"Compression"') ]
]

{ #category : 'tests - damaged files' }
AvroFileTest >> testHugeSizes [
	"A length of two billion in a small file is refused without taking the memory."

	| header |
	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |  ].
	header := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	self
		assert: (self errorOf: header , #[ 2 128 128 128 128 16 0 0 ])
		equals: 'a block should have 2147483648 bytes, and only 67108864 are allowed'.
	self assert: (self errorOf: header , #[ 2 128 128 128 32 0 0 ]) equals: 'the file ends inside a block'.
	self assert: (self errorOf: header , #[ 2 1 0 0 ]) equals: 'a block has a negative size'.
	self assert: (self errorOf: header , #[ 1 1 0 0 ]) equals: 'a block has a negative number of records'.
	self assert: (self errorOf: header , (ByteArray new: 11 withAll: 255)) equals: 'a number has more than 10 bytes'
]

{ #category : 'tests - appending' }
AvroFileTest >> testIsCompleteKeepsThePosition [

	| bytes |
	self writeNumbers: 30 codec: 'null'.
	bytes := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	{
		(bytes -> true).
		(bytes allButLast -> false) } do: [ :each |
			| reader |
			reader := AvroFileReader on: each key readStream.
			self assert: reader next equals: 1.
			self assert: reader isComplete equals: each value.
			self assert: reader next equals: 2 ]
]

{ #category : 'tests - positions' }
AvroFileTest >> testMarkerAcrossChunks [
	"The search takes some thousand bytes at a time, and a marker may be on both sides of a border."

	#( 65500 65510 65515 65520 65530 65536 ) do: [ :size |
			file avroWrite: (AvroSchema fromString: '"bytes"') do: [ :writer |
					writer
						nextPut: (ByteArray new: size);
						flush;
						nextPut: #[ 1 ] ].
			file avroReadDo: [ :reader |
					reader goToBlockAfter: 100.
					self assert: reader upToEnd equals: #( #[ 1 ] ) ] ]
]

{ #category : 'tests - shared files' }
AvroFileTest >> testMarkerInMetadata [
	"The names in the header of this file have the marker among them, and its value is no text."

	(AvroRepository fileAt: #( 'avro-1.12.2' 'syncInMeta.avro' )) avroReadDo: [ :reader |
			| records |
			records := reader upToEnd.
			self assert: records size equals: 6001.
			self assert: records first values equals: #( 1 'Dante' 'Hicks' '(0)' 32 ) ]
]

{ #category : 'tests - writing' }
AvroFileTest >> testMetadata [

	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |
			writer
				metadataAt: 'made by' put: 'a test';
				metadataAt: 'bytes' put: #[ 255 254 ].
			self should: [ writer metadataAt: 'avro.codec' put: 'deflate' ] raise: AvroFileError.
			writer nextPut: 1.
			self should: [ writer metadataAt: 'late' put: 'x' ] raise: AvroFileError.
			self should: [ writer codecName: 'deflate' ] raise: AvroFileError ].
	file avroReadDo: [ :reader |
			self assert: (reader metadataAt: 'made by') equals: 'a test'.
			self assert: (reader metadata at: 'bytes') equals: #[ 255 254 ].
			self assert: (reader metadataAt: 'bytes') isNil.
			self assert: (reader metadataAt: 'none') isNil ]
]

{ #category : 'tests - damaged files' }
AvroFileTest >> testNoAvroFile [

	self assert: (self errorOf: #[  ]) equals: 'the file ends inside the header'.
	self
		assert: (self errorOf: 'PK, no Avro file' asByteArray)
		equals: 'this is no Avro file: it does not begin with "Obj" and the version 1'
]

{ #category : 'tests - positions' }
AvroFileTest >> testPartsOfFile [
	"Each record is in one part only, whatever the size of the parts."

	self writeNumbers: 100 codec: 'null'.
	file avroReadDo: [ :reader |
			#( 1 7 16 50 1000 ) do: [ :size |
					| records |
					records := OrderedCollection new.
					0 to: file size by: size do: [ :start | reader recordsFrom: start to: start + size do: [ :each | records add: each ] ].
					self assert: records asArray equals: (1 to: 100) asArray ] ]
]

{ #category : 'tests - reading' }
AvroFileTest >> testReadUnknownCodec [
	"The schema and the number of records can be read all the same."

	AvroRepository fileWithUnknownCodec avroReadDo: [ :reader |
			self assert: reader schema fullName equals: 'test.Weather'.
			self assert: reader recordCount equals: 5.
			self should: [ reader next ] raise: AvroMissingCodecError withExceptionDo: [ :error |
					self assert: error codecName equals: 'nobody'.
					self assert: (error messageText includesSubstring: 'the specification does not have it') ] ]
]

{ #category : 'tests - positions' }
AvroFileTest >> testRecordCount [

	self writeNumbers: 1000 codec: 'deflate'.
	file avroReadDo: [ :reader |
			reader next.
			self assert: reader recordCount equals: 1000.
			self assert: reader next equals: 2 ]
]

{ #category : 'tests - positions' }
AvroFileTest >> testSkip [

	self writeNumbers: 1000 codec: 'null'.
	file avroReadDo: [ :reader |
			self assert: reader next equals: 1.
			reader skip: 3.
			self assert: reader next equals: 5.
			reader skip: 700.
			self assert: reader next equals: 706.
			reader skip: 1000.
			self assert: reader atEnd.
			reader goToStart.
			self assert: reader next equals: 1 ]
]

{ #category : 'tests - writing' }
AvroFileTest >> testUnknownCodec [

	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |
			#( 'snappy' 'zstandard' 'bzip2' 'xz' 'mine' ) do: [ :each |
					(AvroCodec names includes: each) ifFalse: [
							self
								should: [ writer codecName: each ]
								raise: AvroMissingCodecError
								withExceptionDo: [ :error | self assert: (error messageText includesSubstring: each) ] ] ] ]
]

{ #category : 'tests - shared files' }
AvroFileTest >> testWeather [

	self assert: (self recordsOf: #( 'avro-1.12.2' 'weather.avro' )) equals: self weather asArray
]

{ #category : 'tests - shared files' }
AvroFileTest >> testWeatherDeflate [

	self assert: (self recordsOf: #( 'avro-main' 'weather-deflate.avro' )) equals: self weather asArray
]

{ #category : 'tests - shared files' }
AvroFileTest >> testWeatherSorted [

	self assertCollection: (self recordsOf: #( 'avro-1.12.2' 'weather-sorted.avro' )) hasSameElements: self weather
]

{ #category : 'tests - writing' }
AvroFileTest >> testWriteAndRead [

	AvroCodec names do: [ :codec |
			self writeNumbers: 1000 codec: codec.
			self assert: (file avroReadDo: [ :reader | reader upToEnd ]) equals: (1 to: 1000) asArray ]
]

{ #category : 'tests - writing' }
AvroFileTest >> testWriteNothing [

	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |  ].
	file avroReadDo: [ :reader |
			self assert: reader schema typeName equals: 'int'.
			self assert: reader atEnd.
			self assert: reader next isNil.
			self assertEmpty: reader upToEnd ]
]

{ #category : 'tests - writing' }
AvroFileTest >> testWriteReplacesTheFile [

	self writeNumbers: 1000 codec: 'null'.
	self writeNumbers: 2 codec: 'null'.
	self assert: (file avroReadDo: [ :reader | reader upToEnd ]) equals: #( 1 2 )
]

{ #category : 'tests - writing' }
AvroFileTest >> testWriteValuesWithoutBytes [

	file avroWrite: (AvroSchema fromString: '"null"') do: [ :writer | writer nextPutAll: (Array new: 250000) ].
	self assert: (file avroReadDo: [ :reader | reader upToEnd ]) equals: (Array new: 250000)
]

{ #category : 'tests - damaged files' }
AvroFileTest >> testWrongNumberOfRecords [

	| header marker |
	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |  ].
	header := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	marker := header last: 16.
	self assert: (self errorOf: header , #[ 2 4 2 4 ] , marker) equals: 'a block has 1 bytes after its last record'.
	self assert: (self errorOf: header , #[ 0 4 2 4 ] , marker) equals: 'a block without records has data'.
	self assert: (self errorOf: header , #[ 6 4 2 4 ] , marker) isNotNil.
	self assert: (self errorOf: header , #[ 4 4 2 4 ] , marker reversed) equals: 'a block does not end with the marker of the file'.
	self assert: (self errorOf: header , #[ 4 4 2 4 ] , marker) isNil
]

{ #category : 'tests - writing' }
AvroFileTest >> testWrongRecordIsLeftOut [
	"The records before and after a wrong one are written."

	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |
			writer nextPut: 1.
			self should: [ writer nextPut: 'two' ] raise: AvroEncodeError.
			writer nextPut: 3 ].
	self assert: (file avroReadDo: [ :reader | reader upToEnd ]) equals: #( 1 3 )
]

{ #category : 'helpers' }
AvroFileTest >> weather [
	"The records of the shared files, from their JSON form."

	| schema |
	schema := AvroSchema fromString: (AvroRepository textAt: #( 'avro-1.12.2' 'weather.avsc' )).
	^ (AvroRepository textAt: #( 'avro-1.12.2' 'weather.json' )) lines
		  reject: [ :line | line isEmpty ]
		  thenCollect: [ :line | schema decodeJson: line ]
]

{ #category : 'helpers' }
AvroFileTest >> writeNumbers: aCount codec: aString [
	"Numbers in blocks of about ten."

	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |
			writer
				codecName: aString;
				blockSize: 10;
				nextPutAll: (1 to: aCount) ]
]
