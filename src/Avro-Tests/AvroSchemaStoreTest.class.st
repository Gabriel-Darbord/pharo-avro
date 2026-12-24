"
I test the messages that name their schema with a fingerprint or with the number of a registry.
"
Class {
	#name : 'AvroSchemaStoreTest',
	#superclass : 'TestCase',
	#instVars : [
		'store',
		'schema'
	],
	#category : 'Avro-Tests-Messages',
	#package : 'Avro-Tests',
	#tag : 'Messages'
}

{ #category : 'running' }
AvroSchemaStoreTest >> setUp [

	super setUp.
	store := AvroSchemaStore new.
	schema := AvroSchema fromString: (AvroRepository textAt: #( 'avro-1.12.2' 'messageV1' 'test_schema.avsc' ))
]

{ #category : 'helpers' }
AvroSchemaStoreTest >> should: aBlock failWith: aString [

	self
		should: aBlock
		raise: AvroDecodeError
		whoseDescriptionIncludes: aString
		description: 'the error does not say: ' , aString
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testBlockGetsAnAbsentSchemaOnce [

	| int asked |
	int := AvroSchema fromString: '"int"'.
	asked := OrderedCollection new.
	store ifAbsent: [ :key |
			asked add: key.
			int ].
	2 timesRepeat: [ self assert: (store decode: #[ 0 0 0 0 7 2 ]) equals: 1 ].
	self assert: asked asArray equals: #( 7 )
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testDamagedMessages [

	store add: schema.
	self should: [ store decode: #[  ] ] failWith: 'neither'.
	self should: [ store decode: #[ 195 2 1 ] ] failWith: 'neither'.
	self should: [ store decode: #[ 195 1 1 2 3 ] ] failWith: 'header'.
	self should: [ store decode: #[ 0 1 2 ] ] failWith: 'header'.
	self should: [ store decode: (schema messageWith: #[ 2 200 ]) ] failWith: 'name'
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testFrameOfARegistry [

	| message |
	message := (AvroSchema fromString: '"string"') encodeFramed: 'Ada' id: 258.
	self assert: message equals: #[ 0 0 0 1 2 6 65 100 97 ].
	store at: 258 put: (AvroSchema fromString: '"string"').
	self assert: (store decode: message) equals: 'Ada'
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testFrameOfBytesHasNoLength [
	"The registry leaves out the length only when the schema is bytes and nothing else."

	| bytes union decimal |
	bytes := AvroSchema fromString: '"bytes"'.
	store at: 42 put: bytes.
	self assert: (bytes encodeFramed: #[ 2 65 ] id: 42) equals: #[ 0 0 0 0 42 2 65 ].
	self assert: ((AvroMapper on: bytes) encodeFramed: #[ 2 65 ] id: 42) equals: #[ 0 0 0 0 42 2 65 ].
	self assert: (store decode: #[ 0 0 0 0 42 2 65 ]) equals: #[ 2 65 ].
	self assert: (store decode: #[ 0 0 0 0 42 ]) equals: #[  ].
	self assert: (store decode: #[ 0 0 0 0 42 65 100 97 ] as: (AvroSchema fromString: '"string"')) equals: 'Ada'.
	self assert: (store decode: #[ 0 0 0 0 42 65 ] mapper: (AvroMapper on: bytes)) equals: #[ 65 ].
	store add: bytes.
	self assert: (store decode: (bytes encodeMessage: #[ 2 65 ])) equals: #[ 2 65 ].
	union := AvroSchema fromString: '["null","bytes"]'.
	self assert: (union encodeFramed: #[ 65 ] id: 1) equals: #[ 0 0 0 0 1 2 2 65 ].
	decimal := AvroSchema fromString: '{"type":"bytes","logicalType":"decimal","precision":4,"scale":2}'.
	store at: 2 put: decimal.
	self assert: (decimal encodeFramed: 1.27s2 id: 2) equals: #[ 0 0 0 0 2 127 ].
	self assert: (store decode: #[ 0 0 0 0 2 127 ]) equals: 1.27s2
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testLargestNumberOfARegistry [

	| int |
	int := AvroSchema fromString: '"int"'.
	store at: 16rFFFFFFFF put: int.
	self assert: (store decode: (int encodeFramed: 1 id: 16rFFFFFFFF)) equals: 1.
	self should: [ int encodeFramed: 1 id: 16r100000000 ] raise: AvroEncodeError.
	self should: [ int encodeFramed: 1 id: -1 ] raise: AvroEncodeError
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testMessageOfAvro [

	| message value |
	message := AvroRepository dataAt: #( 'avro-1.12.2' 'messageV1' 'test_message.bin' ).
	store add: schema.
	value := store decode: message.
	self assert: value values equals: #( 42 'Bill' #( 'dog_lover' 'cat_hater' ) ).
	self assert: (schema encodeMessage: value) equals: message
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testObjectOfAClass [

	| mapper point |
	schema := AvroSchema fromString:
		          '{"type":"record","name":"Point","fields":[{"name":"x","type":"int"},{"name":"y","type":"int"}]}'.
	mapper := AvroMapper on: schema.
	mapper mapClass: Point.
	store add: schema.
	store at: 1 put: schema.
	point := 3 @ 4.
	self assert: (store decode: (mapper encodeMessage: point) mapper: mapper) equals: point.
	self assert: (store decode: (mapper encodeFramed: point id: 1) mapper: mapper) equals: point
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testUnknownSchema [

	self should: [ store decode: #[ 195 1 1 2 3 4 5 6 7 8 0 ] ] raise: AvroUnknownSchemaError withExceptionDo: [ :error |
			self assert: error key equals: #[ 1 2 3 4 5 6 7 8 ].
			self assert: (error messageText includesSubstring: '0102030405060708') ].
	self
		should: [ store decode: #[ 0 0 0 0 7 0 ] ]
		raise: AvroUnknownSchemaError
		withExceptionDo: [ :error | self assert: error key equals: 7 ]
]

{ #category : 'tests' }
AvroSchemaStoreTest >> testValueOfAnotherSchema [

	| long int |
	int := AvroSchema fromString: '"int"'.
	long := AvroSchema fromString: '"double"'.
	store add: int.
	self assert: (store decode: (int encodeMessage: 3) as: long) class equals: 3.0 class
]
