"
I test the bytes of each type, both ways, and the errors with their places.
"
Class {
	#name : 'AvroBinaryTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Binary',
	#package : 'Avro-Tests',
	#tag : 'Binary'
}

{ #category : 'helpers' }
AvroBinaryTest >> assert: aValue as: aSchemaText failsAt: aPlace because: aReason [

	[ (AvroSchema fromString: aSchemaText) encode: aValue ]
		on: AvroEncodeError
		do: [ :error |
				self assert: error reason equals: aReason.
				^ self assert: error place equals: aPlace ].
	self fail: ('{1} was accepted' format: { aValue })
]

{ #category : 'helpers' }
AvroBinaryTest >> assert: aValue as: aSchemaText isWritten: aByteArray [

	| schema result |
	schema := AvroSchema fromString: aSchemaText.
	self assert: (schema encode: aValue) equals: aByteArray.
	result := schema decode: aByteArray.
	self assert: result equals: aValue.
	self assert: result class equals: aValue class
]

{ #category : 'helpers' }
AvroBinaryTest >> assert: aByteArray readAs: aSchemaText failsAt: aPlace because: aReason [

	[ (AvroSchema fromString: aSchemaText) decode: aByteArray ]
		on: AvroDecodeError
		do: [ :error |
				self assert: error reason equals: aReason.
				^ self assert: error place equals: aPlace ].
	self fail: ('{1} was accepted' format: { aByteArray })
]

{ #category : 'tests - complex types' }
AvroBinaryTest >> testArray [

	self assert: #(  ) as: '{"type":"array","items":"long"}' isWritten: #[ 0 ].
	self assert: #( 3 27 ) as: '{"type":"array","items":"long"}' isWritten: #[ 4 6 54 0 ].
	self
		assert: ((AvroSchema fromString: '{"type":"array","items":"long"}') encode: (OrderedCollection with: 3 with: 27))
		equals: #[ 4 6 54 0 ].
	self
		assert: 'ab'
		as: '{"type":"array","items":"string"}'
		failsAt: ''
		because: '''ab'', which is of class ByteString, is not an ordered collection'
]

{ #category : 'tests - complex types' }
AvroBinaryTest >> testArrayInBlocks [
	"Two blocks, and the second one has its size in front."

	| schema bytes |
	schema := AvroSchema fromString: '{"type":"array","items":"long"}'.
	bytes := #[ 2 6 3 4 8 10 0 ].
	self assert: (schema decode: bytes) equals: #( 3 4 5 ).
	self
		assert: ((AvroDecoder on: bytes)
				 skip: schema;
				 position)
		equals: 8
]

{ #category : 'tests - complex types' }
AvroBinaryTest >> testArrayOfManyElements [
	"The room for the elements grows while they are read, also over many small blocks."

	| schema |
	schema := AvroSchema fromString: '{"type":"array","items":"int"}'.
	#( 63 64 65 128 129 1000 ) do: [ :size |
			self assert: (schema decode: (schema encode: (1 to: size))) equals: (1 to: size) asArray.
			self
				assert: (schema decode: (ByteArray streamContents: [ :stream |
								  size timesRepeat: [ stream nextPutAll: #[ 2 8 ] ].
								  stream nextPut: 0 ]))
				equals: (Array new: size withAll: 4) ]
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testBoolean [

	self assert: false as: '"boolean"' isWritten: #[ 0 ].
	self assert: true as: '"boolean"' isWritten: #[ 1 ].
	self
		assert: 1
		as: '"boolean"'
		failsAt: ''
		because: '1, which is of class SmallInteger, is not true or false'.
	self
		assert: #[ 2 ]
		readAs: '"boolean"'
		failsAt: ''
		because: 'a boolean is the byte 0 or 1, not 2'
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testBytes [

	self assert: #[ 0 255 ] as: '"bytes"' isWritten: #[ 4 0 255 ].
	self
		assert: 'a'
		as: '"bytes"'
		failsAt: ''
		because: '''a'', which is of class ByteString, is not a ByteArray'
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testBytesOfTwoMegabytes [

	| schema bytes |
	schema := AvroSchema fromString: '"bytes"'.
	bytes := ByteArray new: 16r200000 withAll: 120.
	self assert: (schema decode: (schema encode: bytes)) equals: bytes
]

{ #category : 'tests - unions' }
AvroBinaryTest >> testDecoderKeepsBranches [

	| schema decoder |
	schema := AvroSchema fromString: '["null","int","long"]'.
	decoder := AvroDecoder on: #[ 4 2 0 ].
	decoder keepsBranches: true.
	self assert: (decoder decode: schema) equals: (AvroBranch named: 'long' value: 1).
	self assert: (decoder decode: schema) isNil
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testDouble [

	self assert: 1.5 as: '"double"' isWritten: #[ 0 0 0 0 0 0 248 63 ].
	self assert: Float negativeInfinity as: '"double"' isWritten: #[ 0 0 0 0 0 0 240 255 ].
	self assert: ((AvroSchema fromString: '"double"') encode: 3 / 2) equals: #[ 0 0 0 0 0 0 248 63 ].
	self
		assert: '1.5'
		as: '"double"'
		failsAt: ''
		because: '''1.5'', which is of class ByteString, is not a number'
]

{ #category : 'tests - encoder' }
AvroBinaryTest >> testEncoderForgetsAValueWithAnError [

	| encoder schema |
	schema := AvroSchema fromString: '{"type":"array","items":"int"}'.
	encoder := AvroEncoder new.
	encoder encode: #( 1 ) as: schema.
	self should: [ encoder encode: #( 1 nil ) as: schema ] raise: AvroEncodeError.
	encoder encode: #( 2 ) as: schema.
	self assert: encoder contents equals: #[ 2 2 0 2 4 0 ]
]

{ #category : 'tests - complex types' }
AvroBinaryTest >> testEnum [

	| text |
	text := '{"type":"enum","name":"E","symbols":["A","B"]}'.
	self assert: #B as: text isWritten: #[ 2 ].
	self assert: ((AvroSchema fromString: text) encode: 'B') equals: #[ 2 ].
	self
		assert: #C
		as: text
		failsAt: ''
		because: '#C, which is of class ByteSymbol, is not a symbol of the enum E'.
	self
		assert: #[ 4 ]
		readAs: text
		failsAt: ''
		because: 'the enum has 2 symbols, and none has the index 2'
]

{ #category : 'tests - places' }
AvroBinaryTest >> testErrorsNameThePlaceInTheRecord [

	self
		assert: {
				('name' -> 3).
				('age' -> nil).
				('tags' -> Dictionary new) } asDictionary
		as: self userSchema
		failsAt: 'name'
		because: '3, which is of class SmallInteger, is not a String'.
	self
		assert: {
				('name' -> 'Ada').
				('age' -> nil).
				('tags' -> (Dictionary with: 'x' -> #( 1.0 nil ))) } asDictionary
		as: self userSchema
		failsAt: 'tags[''x''][2]'
		because: 'nil, which is of class UndefinedObject, is not a number'.
	self
		assert: #[ 6 65 100 97 2 72 2 2 120 4 0 0 0 0 0 0 240 63 0 0 ]
		readAs: self userSchema
		failsAt: 'tags[''x'']'
		because: 'a block should have 2 items, and only 10 bytes are left'.
	self
		assert: #[ 6 65 100 97 2 128 ]
		readAs: self userSchema
		failsAt: 'age'
		because: 'the data ends where an int should be'
]

{ #category : 'tests - complex types' }
AvroBinaryTest >> testFixed [

	self assert: #[ 1 2 ] as: '{"type":"fixed","name":"F","size":2}' isWritten: #[ 1 2 ].
	self
		assert: #[ 1 ]
		as: '{"type":"fixed","name":"F","size":2}'
		failsAt: ''
		because: '#[1], which is of class ByteArray, is not a ByteArray of size 2'
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testFloat [

	self assert: 1.5 as: '"float"' isWritten: #[ 0 0 192 63 ].
	self assert: Float infinity as: '"float"' isWritten: #[ 0 0 128 127 ].
	self
		assert: 1.0e39
		as: '"float"'
		failsAt: ''
		because: '1.0e39 is too large for 32 bits'.
	self assert: ((AvroSchema fromString: '"float"') decode: #[ 0 0 192 127 ]) isNaN
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testFloatThatIsTooLarge [
	"An infinity can be written. A finite number does not become one."

	#( '"float"' '"double"' ) do: [ :type |
			| schema |
			schema := AvroSchema fromString: type.
			self should: [ schema encode: (10 raisedTo: 400) ] raise: AvroEncodeError.
			self should: [ schema encode: (10 raisedTo: 400) negated / 3 ] raise: AvroEncodeError.
			self
				should: [
						AvroSchema fromString: ('\{"type":"record","name":"R","fields":[\{"name":"x","type":{1},"default":1{2}\}]\}' format: {
									 type.
									 (String new: 400 withAll: $0) }) ]
				raise: AvroSchemaError.
			self assert: (schema decode: (schema encode: Float negativeInfinity)) equals: Float negativeInfinity ]
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testInt [
	"The table of the specification, then the ends."

	{
		(0 -> #[ 0 ]).
		(-1 -> #[ 1 ]).
		(1 -> #[ 2 ]).
		(-2 -> #[ 3 ]).
		(2 -> #[ 4 ]).
		(-64 -> #[ 127 ]).
		(64 -> #[ 128 1 ]).
		(16r7FFFFFFF -> #[ 254 255 255 255 15 ]).
		(-16r80000000 -> #[ 255 255 255 255 15 ]) } do: [ :each | self assert: each key as: '"int"' isWritten: each value ].
	self
		assert: 16r80000000
		as: '"int"'
		failsAt: ''
		because: '2147483648, which is of class SmallInteger, is not an integer of 32 bits'.
	self
		assert: 1.0
		as: '"int"'
		failsAt: ''
		because: '1.0, which is of class SmallFloat64, is not an integer of 32 bits'.
	self
		assert: #[ 254 255 255 255 31 ]
		readAs: '"int"'
		failsAt: ''
		because: 'an int has more than 32 bits'
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testLong [

	{
		(0 -> #[ 0 ]).
		(-65 -> #[ 129 1 ]).
		(16r7FFFFFFFFFFFFFFF -> #[ 254 255 255 255 255 255 255 255 255 1 ]).
		(-16r8000000000000000 -> #[ 255 255 255 255 255 255 255 255 255 1 ]) } do: [ :each |
		self assert: each key as: '"long"' isWritten: each value ].
	self
		assert: 1 << 63
		as: '"long"'
		failsAt: ''
		because: '9223372036854775808, which is of class LargePositiveInteger, is not an integer of 64 bits'
]

{ #category : 'tests - complex types' }
AvroBinaryTest >> testMap [

	self assert: Dictionary new as: '{"type":"map","values":"int"}' isWritten: #[ 0 ].
	self assert: (Dictionary with: 'a' -> 1) as: '{"type":"map","values":"int"}' isWritten: #[ 2 2 97 2 0 ].
	self
		assert: (Dictionary with: 1 -> 1)
		as: '{"type":"map","values":"int"}'
		failsAt: ''
		because: '1, which is of class SmallInteger, is not a String, and all keys of a map are'.
	self
		assert: 3
		as: '{"type":"map","values":"int"}'
		failsAt: ''
		because: '3, which is of class SmallInteger, is not a Dictionary'
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testNull [

	self assert: nil as: '"null"' isWritten: #[  ]
]

{ #category : 'tests - complex types' }
AvroBinaryTest >> testRecord [

	| schema bytes record |
	schema := AvroSchema fromString: self userSchema.
	bytes := schema encode: {
			         ('name' -> 'Ada').
			         ('age' -> 36).
			         ('tags' -> (Dictionary with: 'x' -> #( 1.0 ))) } asDictionary.
	self assert: bytes equals: #[ 6 65 100 97 2 72 2 2 120 2 0 0 0 0 0 0 240 63 0 0 ].
	record := schema decode: bytes.
	self assert: record schema identicalTo: schema.
	self assert: (record at: 'name') equals: 'Ada'.
	self assert: (record at: 'age') equals: 36.
	self assert: ((record at: 'tags') at: 'x') equals: #( 1.0 ).
	self assert: (schema encode: record) equals: bytes
]

{ #category : 'tests' }
AvroBinaryTest >> testRecordNeedsAllItsFields [

	self
		assert: (Dictionary with: 'name' -> 'Ada' with: 'age' -> nil)
		as: self userSchema
		failsAt: ''
		because: 'the field "tags" has no value'.
	self
		assert: {
				('name' -> 'Ada').
				('age' -> nil).
				('tags' -> Dictionary new).
				('size' -> 3) } asDictionary
		as: self userSchema
		failsAt: ''
		because: 'the record User has no field ''size'''.
	self
		assert: 'Ada'
		as: self userSchema
		failsAt: ''
		because: '''Ada'', which is of class ByteString, is not a record: an AvroRecord, a Dictionary, or an object whose class has a mapping'
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testString [

	self assert: 'foo' as: '"string"' isWritten: #[ 6 102 111 111 ].
	self assert: '' as: '"string"' isWritten: #[ 0 ].
	self assert: (String with: (Character value: 233)) as: '"string"' isWritten: #[ 4 195 169 ].
	self assert: (String with: (Character value: 16r1F600)) as: '"string"' isWritten: #[ 8 240 159 152 128 ].
	self
		assert: #[ 97 ]
		as: '"string"'
		failsAt: ''
		because: '#[97], which is of class ByteArray, is not a String'
]

{ #category : 'tests - primitive types' }
AvroBinaryTest >> testStringThatHasNoUtf8 [

	self
		assert: (String with: (Character value: 16rD800))
		as: '"string"'
		failsAt: ''
		because: 'the string has half of a surrogate pair, which is not a character'.
	#( #[ 2 128 ] #[ 2 195 ] #[ 4 192 128 ] #[ 6 237 160 128 ] #[ 8 244 144 128 128 ] #[ 6 224 128 128 ] #[ 4 195 40 ] ) do: [ :each |
			self
				assert: each
				readAs: '"string"'
				failsAt: ''
				because: 'the bytes of a string are not UTF-8' ]
]

{ #category : 'tests - unions' }
AvroBinaryTest >> testUnionReadsTheValueAlone [

	self assert: 'a' as: '["null","string"]' isWritten: #[ 2 2 97 ].
	self assert: nil as: '["null","string"]' isWritten: #[ 0 ]
]

{ #category : 'tests - unions' }
AvroBinaryTest >> testUnionTakesTheBranchThatFits [

	| text |
	text := '["null","boolean","int","long","double","bytes","string",{"type":"enum","name":"E","symbols":["A"]},{"type":"array","items":"int"},{"type":"map","values":"int"}]'.
	{
		(nil -> 0).
		(true -> 1).
		(3 -> 2).
		(16r80000000 -> 3).
		(0.5 -> 4).
		(#[ 1 ] -> 5).
		('x' -> 6).
		('A' -> 6).
		(#A -> 7).
		(#( 1 ) -> 8).
		(Dictionary new -> 9) } do: [ :each |
		self assert: ((AvroSchema fromString: text) encode: each key) first equals: each value * 2 ]
]

{ #category : 'tests - unions' }
AvroBinaryTest >> testUnionTakesTheRecordWithTheFields [

	| schema value |
	schema := AvroSchema fromString:
		          '[{"type":"record","name":"A","fields":[{"name":"a","type":"int"}]},{"type":"record","name":"B","fields":[{"name":"b","type":"int"}]}]'.
	self assert: (schema encode: (Dictionary with: 'b' -> 1)) equals: #[ 2 2 ].
	value := schema decode: #[ 2 2 ].
	self assert: value schema name equals: 'B'.
	self assert: (schema encode: value) equals: #[ 2 2 ]
]

{ #category : 'tests - unions' }
AvroBinaryTest >> testUnionThatFitsNoBranch [

	self
		assert: 'x'
		as: '["null","boolean","int"]'
		failsAt: ''
		because: '''x'', which is of class ByteString, is not a value of the union of null, boolean, int'
]

{ #category : 'tests - unions' }
AvroBinaryTest >> testUnionWithMoreThanOneBranchThatFits [

	| text schema |
	text := '["null",{"type":"fixed","name":"x.A","size":1},{"type":"fixed","name":"x.B","size":1}]'.
	self
		assert: #[ 7 ]
		as: text
		failsAt: ''
		because: 'the value fits more than one type of the union of null, x.A, x.B: an AvroBranch says which one is meant'.
	schema := AvroSchema fromString: text.
	self assert: (schema encode: (AvroBranch named: 'x.B' value: #[ 7 ])) equals: #[ 4 7 ].
	self assert: (schema encode: (AvroBranch named: 'A' value: #[ 7 ])) equals: #[ 2 7 ].
	self
		assert: (AvroBranch named: 'C' value: #[ 7 ])
		as: text
		failsAt: ''
		because: 'the union has no type "C", only null, x.A, x.B'
]

{ #category : 'tests - encoder' }
AvroBinaryTest >> testValueThatContainsItselfIsRefused [

	| schema value |
	schema := AvroSchema fromString: '{"type":"record","name":"Node","fields":[{"name":"next","type":["null","Node"]}]}'.
	value := schema newRecord.
	value at: 'next' put: value.
	self should: [ schema encode: value ] raise: AvroEncodeError
]

{ #category : 'helpers' }
AvroBinaryTest >> userSchema [

	^ '{"type":"record","name":"User","fields":[{"name":"name","type":"string"},{"name":"age","type":["null","int"]},{"name":"tags","type":{"type":"map","values":{"type":"array","items":"double"}}}]}'
]
