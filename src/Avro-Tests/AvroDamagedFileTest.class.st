"
I read many damaged files. Each one has to give values or an AvroError, soon, and without taking much memory.

A file is damaged in three ways: anywhere, in its header, or in the data of a block before it is packed. The last way matters, because the marker after a block shows most of the other damage at once.

The environment variable AVRO_DAMAGED_FILES says how many files I read, 600 when it is not set.
"
Class {
	#name : 'AvroDamagedFileTest',
	#superclass : 'TestCase',
	#instVars : [
		'random',
		'schema',
		'originals',
		'longestTime',
		'mostBytes'
	],
	#category : 'Avro-Tests-Files',
	#package : 'Avro-Tests',
	#tag : 'Files'
}

{ #category : 'helpers' }
AvroDamagedFileTest >> damagedBlock [
	"The data of one block is damaged, and then packed as if it were right."

	| codec header long data packed count |
	codec := random next < 0.5
		         ifTrue: [ AvroNullCodec new ]
		         ifFalse: [ AvroDeflateCodec new ].
	header := ByteArray streamContents: [ :out |
			          (AvroFileWriter on: out schema: schema)
				          codecName: codec name;
				          close ].
	long := AvroSchema fromString: '"long"'.
	count := random nextInteger: 5.
	data := ByteArray streamContents: [ :out |
		        count timesRepeat: [ out nextPutAll: (schema encode: (self record: (random nextInteger: 40))) ] ].
	packed := codec pack: (AvroRepository damage: data with: random).
	^ ByteArray streamContents: [ :out |
			  out
				  nextPutAll: header;
				  nextPutAll: (long encode: count);
				  nextPutAll: (long encode: packed size);
				  nextPutAll: packed;
				  nextPutAll: (header last: 16) ]
]

{ #category : 'helpers' }
AvroDamagedFileTest >> damagedHeader [
	"The header is where the schema is."

	| original size |
	original := originals atRandom: random.
	size := schema jsonString size + 60.
	^ (AvroRepository damage: (original first: size) with: random) , (original allButFirst: size)
]

{ #category : 'accessing' }
AvroDamagedFileTest >> defaultTimeLimit [

	^ 1 hour
]

{ #category : 'helpers' }
AvroDamagedFileTest >> fileWithCodec: aString [

	| file |
	file := FileSystem memory / 'sample.avro'.
	file avroWrite: schema do: [ :writer |
			writer codecName: aString.
			writer blockSize: 1500.
			1 to: 40 do: [ :each | writer nextPut: (self record: each) ] ].
	^ file binaryReadStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'helpers' }
AvroDamagedFileTest >> nextDamagedFile [

	| way |
	way := random nextInteger: 4.
	way = 1 ifTrue: [ ^ AvroRepository damage: (originals atRandom: random) with: random ].
	way = 2 ifTrue: [ ^ self damagedHeader ].
	^ self damagedBlock
]

{ #category : 'helpers' }
AvroDamagedFileTest >> nodeOfDepth: anInteger [

	^ {
		  ('label' -> (ByteArray new: anInteger withAll: 65)).
		  ('children' -> ((1 to: anInteger) collect: [ :each | each printString -> (self nodeOfDepth: anInteger - 1) ]) asDictionary) }
		  asDictionary
]

{ #category : 'accessing' }
AvroDamagedFileTest >> numberOfFiles [

	^ (OSEnvironment current at: 'AVRO_DAMAGED_FILES' ifAbsent: [ '600' ]) asInteger
]

{ #category : 'helpers' }
AvroDamagedFileTest >> read: aByteArray [
	"Read the file until its end or its first error, as it is or with another schema. Any other error than mine ends the test."

	| reader count |
	count := 0.
	[
		reader := AvroFileReader on: aByteArray readStream.
		random next < 0.3 ifTrue: [ reader readerSchema: (AvroSchema fromString: self readerText) ].
		[ reader atEnd ] whileFalse: [
				reader next.
				count := count + 1 ] ]
		on: AvroError
		do: [ :error | self deny: error messageText isEmpty ].
	^ count
]

{ #category : 'helpers' }
AvroDamagedFileTest >> readerText [
	"Fields are gone, are new, have another name, or have a larger type."

	^ '{"type":"record","name":"Sample","fields":[
	{"name":"id","type":"double"},
	{"name":"title","type":["null","string"],"aliases":["name"]},
	{"name":"size","type":["double","string"]},
	{"name":"added","type":{"type":"array","items":"int"},"default":[1,2]},
	{"name":"kind","type":{"type":"enum","name":"Kind","symbols":["A","Z"],"default":"Z"}},
	{"name":"tree","type":{"type":"record","name":"Node","fields":[
		{"name":"children","type":{"type":"map","values":"Node"}}]}}]}'
]

{ #category : 'helpers' }
AvroDamagedFileTest >> record: anInteger [

	^ {
		  ('id' -> (anInteger * 1000003)).
		  ('name' -> ('name ' , anInteger printString)).
		  ('active' -> anInteger even).
		  ('size' -> (#( nil 5 2.5 ) at: anInteger \\ 3 + 1)).
		  ('numbers' -> ((1 to: anInteger \\ 5) collect: [ :each | each / 4.0 ])).
		  ('nothing' -> (Array new: anInteger \\ 4)).
		  ('kind' -> (#( 'A' 'B' 'C' ) at: anInteger \\ 3 + 1)).
		  ('key' -> #[ 1 2 3 4 ]).
		  ('tree' -> (self nodeOfDepth: anInteger \\ 4)).
		  ('price' -> (anInteger / 100)).
		  ('amount' -> (anInteger / 1000)).
		  ('uuid' -> (UUID fromString: '123e4567-e89b-12d3-a456-426614174000')).
		  ('day' -> (Date year: 2024 month: 2 day: anInteger \\ 28 + 1)).
		  ('time' -> (Time fromSeconds: anInteger)).
		  ('at' -> (DateAndTime fromUnixTime: anInteger * 100000)).
		  ('there' -> (DateAndTime fromUnixTime: anInteger * 100000)).
		  ('length' -> (AvroDuration months: 1 days: anInteger milliseconds: 5)) } asDictionary
]

{ #category : 'accessing' }
AvroDamagedFileTest >> result [
	"For a long run that somebody watches."

	^ 'at most {1} bytes and {2} ms for a file' format: {
			  mostBytes.
			  longestTime }
]

{ #category : 'helpers' }
AvroDamagedFileTest >> schemaText [

	^ '{"type":"record","name":"Sample","namespace":"org.example","fields":[
	{"name":"id","type":"long"},
	{"name":"name","type":"string"},
	{"name":"active","type":"boolean","default":true},
	{"name":"size","type":["null","int","double"],"default":null},
	{"name":"numbers","type":{"type":"array","items":"float"}},
	{"name":"nothing","type":{"type":"array","items":"null"}},
	{"name":"kind","type":{"type":"enum","name":"Kind","symbols":["A","B","C"]}},
	{"name":"key","type":{"type":"fixed","name":"Key","size":4}},
	{"name":"tree","type":{"type":"record","name":"Node","fields":[
		{"name":"label","type":"bytes"},
		{"name":"children","type":{"type":"map","values":"Node"}}]}},
	{"name":"price","type":{"type":"bytes","logicalType":"decimal","precision":9,"scale":2}},
	{"name":"amount","type":{"type":"bytes","logicalType":"big-decimal"}},
	{"name":"uuid","type":{"type":"string","logicalType":"uuid"}},
	{"name":"day","type":{"type":"int","logicalType":"date"}},
	{"name":"time","type":{"type":"int","logicalType":"time-millis"}},
	{"name":"at","type":{"type":"long","logicalType":"timestamp-micros"}},
	{"name":"there","type":{"type":"long","logicalType":"local-timestamp-nanos"}},
	{"name":"length","type":{"type":"fixed","name":"Length","size":12,"logicalType":"duration"}}]}'
]

{ #category : 'running' }
AvroDamagedFileTest >> setUp [

	super setUp.
	random := Random seed: 62.
	longestTime := 0.
	mostBytes := 0.
	schema := AvroSchema fromString: self schemaText.
	originals := #( 'null' 'deflate' ) collect: [ :each | self fileWithCodec: each ]
]

{ #category : 'tests' }
AvroDamagedFileTest >> testDamagedFiles [
	"The virtual machine counts the bytes of all objects made. That is more than what is in memory at once, so the limit is a strict one."

	| records |
	records := 0.
	self numberOfFiles timesRepeat: [
			| file bytes time |
			file := self nextDamagedFile.
			bytes := Smalltalk vm parameterAt: 34.
			time := [ records := records + (self read: file) ] timeToRun.
			mostBytes := mostBytes max: (Smalltalk vm parameterAt: 34) - bytes.
			longestTime := longestTime max: time asMilliSeconds ].
	self assert: records > self numberOfFiles.
	self assert: mostBytes < 200000000.
	self assert: longestTime < 10000
]
