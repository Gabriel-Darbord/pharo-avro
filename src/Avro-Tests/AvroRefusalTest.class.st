"
I test that bytes from a stranger give an error at once, and not a loop or a full memory.
"
Class {
	#name : 'AvroRefusalTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Binary',
	#package : 'Avro-Tests',
	#tag : 'Binary'
}

{ #category : 'helpers' }
AvroRefusalTest >> bytesOf: aCollection [
	"Longs one after the other."

	| encoder |
	encoder := AvroEncoder new.
	aCollection do: [ :each | encoder writeLong: each ].
	^ encoder contents
]

{ #category : 'helpers' }
AvroRefusalTest >> refuse: aByteArray as: aSchemaText [
	"Neither reading nor going over the value may take long or fill the memory."

	| schema |
	schema := AvroSchema fromString: aSchemaText.
	self shouldnt: [ self should: [ schema decode: aByteArray ] raise: AvroDecodeError ] takeMoreThan: 2 seconds.
	self
		shouldnt: [
				self
					should: [
							(AvroDecoder on: aByteArray)
								skip: schema;
								checkAtEnd ]
					raise: AvroDecodeError ]
		takeMoreThan: 2 seconds
]

{ #category : 'helpers' }
AvroRefusalTest >> shouldnt: aBlock takeMoreThan: aDuration [

	self assert: aBlock timeToRun <= aDuration
]

{ #category : 'tests' }
AvroRefusalTest >> testBytesAfterTheValue [

	self refuse: #[ 2 2 ] as: '"int"'
]

{ #category : 'tests' }
AvroRefusalTest >> testDataThatEndsTooEarly [

	| schema bytes |
	schema := AvroSchema fromString:
		          '{"type":"record","name":"A","fields":[{"name":"a","type":"int"},{"name":"b","type":"double"},{"name":"c","type":"float"},{"name":"d","type":"string"},{"name":"e","type":"boolean"},{"name":"f","type":{"type":"fixed","name":"F","size":3}},{"name":"g","type":{"type":"array","items":"long"}}]}'.
	bytes := schema encode: {
			         ('a' -> 1000).
			         ('b' -> 1).
			         ('c' -> 1).
			         ('d' -> 'xyz').
			         ('e' -> true).
			         ('f' -> #[ 1 2 3 ]).
			         ('g' -> #( 1 2 )) } asDictionary.
	0 to: bytes size - 1 do: [ :size |
			self should: [ schema decode: (bytes first: size) ] raise: AvroDecodeError.
			self should: [ (AvroDecoder on: (bytes first: size)) skip: schema ] raise: AvroDecodeError ]
]

{ #category : 'tests' }
AvroRefusalTest >> testLengthOfTwoBillion [

	self refuse: (self bytesOf: #( 2000000000 1 2 )) as: '"bytes"'.
	self refuse: (self bytesOf: #( 2000000000 1 2 )) as: '"string"'.
	self refuse: (self bytesOf: #( 2000000000 1 2 )) as: '{"type":"array","items":"int"}'.
	self refuse: (self bytesOf: #( 2000000000 1 2 )) as: '{"type":"map","values":"int"}'.
	self refuse: #[ 1 2 3 ] as: '{"type":"fixed","name":"F","size":2000000000}'
]

{ #category : 'tests' }
AvroRefusalTest >> testLimitOfValuesThatTakeNoByte [

	| schema decoder |
	schema := AvroSchema fromString: '{"type":"array","items":"null"}'.
	decoder := AvroDecoder on: #[ 6 0 6 0 ].
	decoder maximumFreeValues: 3.
	self assert: (decoder decode: schema) equals: #( nil nil nil ).
	self assert: (decoder decode: schema) equals: #( nil nil nil ).
	decoder position: 1.
	decoder maximumFreeValues: 2.
	self should: [ decoder decode: schema ] raise: AvroDecodeError
]

{ #category : 'tests' }
AvroRefusalTest >> testNumberThatNeverEnds [

	self refuse: (ByteArray new: 1000000 withAll: 255) as: '"int"'.
	self refuse: (ByteArray new: 1000000 withAll: 255) as: '"long"'
]

{ #category : 'tests' }
AvroRefusalTest >> testRejectionsOfAvro [
	"The inputs that Avro asks every reader to refuse."

	| vectors |
	vectors := (AvroRepository jsonAt: #( 'avro-main' 'binary-rejections.json' )) at: 'vectors'.
	self assert: vectors size equals: 9.
	vectors do: [ :each | self refuse: (ByteArray readHexFrom: (each at: 'bytesHex')) as: (each at: 'schema') ]
]

{ #category : 'tests' }
AvroRefusalTest >> testSchemaThatNeverEnds [
	"The record contains itself without a choice, so no value of it has an end."

	self refuse: #[ 0 0 ] as: '{"type":"record","name":"R","fields":[{"name":"next","type":"R"}]}'
]

{ #category : 'tests' }
AvroRefusalTest >> testValuesInsideEachOther [

	| schema bytes decoder |
	schema := '{"type":"record","name":"Node","fields":[{"name":"next","type":["null","Node"]}]}'.
	bytes := ByteArray new: 1000000 withAll: 2.
	self refuse: bytes as: schema.
	decoder := AvroDecoder on: #[ 2 2 0 ].
	decoder maximumDepth: 2.
	self should: [ decoder decode: (AvroSchema fromString: schema) ] raise: AvroDecodeError
]

{ #category : 'tests' }
AvroRefusalTest >> testValuesThatTakeNoByte [

	#( '"null"' '{"type":"record","name":"R","fields":[]}' '{"type":"record","name":"R","fields":[{"name":"a","type":"null"}]}'
	   '{"type":"fixed","name":"F","size":0}' ) do: [ :each |
			| schema |
			schema := '\{"type":"array","items":{1}\}' format: { each }.
			self refuse: (self bytesOf: #( 2000000000 0 )) as: schema.
			self refuse: (self bytesOf: #( -2000000000 0 0 )) as: schema ]
]

{ #category : 'tests' }
AvroRefusalTest >> testValuesThatTakeNoByteInManyBlocks [

	| bytes |
	bytes := ByteArray streamContents: [ :stream |
			         100 timesRepeat: [ stream nextPutAll: (self bytesOf: #( 900000 )) ].
			         stream nextPut: 0 ].
	self refuse: bytes as: '{"type":"array","items":"null"}'
]
