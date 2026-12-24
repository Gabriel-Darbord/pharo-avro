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
AvroRefusalTest >> shouldnt: aBlock allocateMoreThan: aSize [
	"Count all bytes that the block takes, also those that are free again after it."

	| before |
	before := Smalltalk vm parameterAt: 34.
	aBlock value.
	self assert: (Smalltalk vm parameterAt: 34) - before <= aSize
]

{ #category : 'helpers' }
AvroRefusalTest >> shouldnt: aBlock takeMoreThan: aDuration [

	self assert: aBlock timeToRun <= aDuration
]

{ #category : 'tests' }
AvroRefusalTest >> testArraysThatClaimTheSameBytes [
	"Each of the arrays inside each other says that it has 20000 elements, and there are 20000 bytes for all of them."

	| text bytes |
	text := '"int"'.
	120 timesRepeat: [ text := '\{"type":"array","items":{1}\}' format: { text } ].
	bytes := (self bytesOf: (Array new: 120 withAll: 20000)) , (ByteArray new: 20000).
	self refuse: bytes as: text.
	self shouldnt: [ self should: [ (AvroSchema fromString: text) decode: bytes ] raise: AvroDecodeError ] allocateMoreThan: 2000000
]

{ #category : 'tests' }
AvroRefusalTest >> testBlockOfNullsThatHasBytes [
	"Five times null needs no byte. Who trusts the ten bytes goes into the next field."

	| schema |
	schema := '{"type":"array","items":"null"}'.
	self refuse: (self bytesOf: #( -5 10 )) , (ByteArray new: 11) as: schema.
	self assert: ((AvroSchema fromString: schema) decode: (self bytesOf: #( -5 0 0 ))) equals: (Array new: 5)
]

{ #category : 'tests' }
AvroRefusalTest >> testBlockThatDoesNotEndWhereItSays [
	"The block has one item of one byte, and says that it has three bytes. A reader without this field goes three bytes further."

	#( '{"type":"array","items":"int"}' '{"type":"map","values":"null"}' ) do: [ :type |
			| schema |
			schema := AvroSchema fromString:
				          ('\{"type":"record","name":"R","fields":[\{"name":"a","type":{1}\},\{"name":"b","type":"bytes"\}]\}' format:
					           { type }).
			self should: [ schema decode: #[ 1 6 0 0 4 0 0 ] ] raise: AvroDecodeError.
			self should: [ schema jsonFromBytes: #[ 1 6 0 0 4 0 0 ] ] raise: AvroDecodeError.
			self assert: ((schema decode: #[ 1 2 0 0 4 0 0 ]) at: 'b') equals: #[ 0 0 ] ]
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
AvroRefusalTest >> testFieldsThatTakeNoByte [
	"Three bytes say that there are 5000 records, and each of them has 256 fields."

	| fields text bytes |
	fields := ',' join: ((1 to: 256) collect: [ :index | '\{"name":"f{1}","type":"null"\}' format: { index } ]).
	text := '\{"type":"array","items":\{"type":"record","name":"R","fields":[{1}]\}\}'.
	bytes := self bytesOf: #( 5000 0 ).
	self refuse: bytes as: (text format: { fields }).
	self should: [ (AvroSchema fromString: (text format: { fields })) jsonFromBytes: bytes ] raise: AvroDecodeError.
	self
		should: [
				(AvroSchema fromString: (text format: { (fields copyReplaceAll: '"null"' with: '"null","default":null') }))
					decode: bytes
					writtenWith: (AvroSchema fromString: (text format: { '' })) ]
		raise: AvroDecodeError.
	self refuse: (self bytesOf: #( 5000 )) , (ByteArray new: 5001) as: (text format: { ('{"name":"b","type":"boolean"},' , fields) })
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
AvroRefusalTest >> testLimitCountsEachValueOnce [
	"The block counts its records, and a record counts its fields."

	#( #( '' 3 ) #( '{"name":"a","type":"null"}' 6 ) #( '{"name":"a","type":{"type":"record","name":"S","fields":[]}}'
	      6 ) ) do: [ :each |
			| text schema resolved |
			text := '\{"type":"array","items":\{"type":"record","name":"{1}","fields":[{2}]\}\}'.
			schema := AvroSchema fromString: (text format: {
						           'R'.
						           each first }).
			resolved := (AvroSchema fromString: (text format: {
						              'other.R'.
						              each first })) readerOf: schema.
			self deny: resolved equals: schema.
			{
				[ :decoder | decoder decode: schema ].
				[ :decoder | decoder skip: schema ].
				[ :decoder | schema readJsonFrom: decoder ].
				[ :decoder | decoder decode: resolved ] } do: [ :read |
					| decoder |
					decoder := AvroDecoder on: #[ 6 0 ].
					decoder maximumFreeValues: each last.
					read value: decoder.
					self assert: decoder atEnd.
					decoder := AvroDecoder on: #[ 6 0 ].
					decoder maximumFreeValues: each last - 1.
					self should: [ read value: decoder ] raise: AvroDecodeError ] ]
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
