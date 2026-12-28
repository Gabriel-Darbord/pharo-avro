"
I test that a wrong schema is refused, with the place and the reason.
"
Class {
	#name : 'AvroSchemaErrorTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Schemas',
	#package : 'Avro-Tests',
	#tag : 'Schemas'
}

{ #category : 'helpers' }
AvroSchemaErrorTest >> assert: aString failsAt: aPlace because: aReason [

	[ AvroSchema fromString: aString ]
		on: AvroSchemaError
		do: [ :error |
				self assert: error reason equals: aReason.
				^ self assert: error place equals: aPlace ].
	self fail: ('{1} was accepted' format: { aString })
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testDefaultOfARecordThatNeedsAField [

	self
		assert:
		'{"type":"record","name":"A","fields":[{"name":"b","type":{"type":"record","name":"B","fields":[{"name":"x","type":"int"}]},"default":{}}]}'
		failsAt: '/fields/0/default'
		because: 'the default does not fit the type of the field: x: the field "x" has no value'
]

{ #category : 'tests - limits' }
AvroSchemaErrorTest >> testDefaultThatGrowsWithoutEndIsRefused [
	"Each record has two of the next one, and all have a default: thirty small records describe a billion values."

	| text |
	text := '{"type":"record","name":"R0","fields":[]}'.
	1 to: 30 do: [ :index |
			text := '\{"type":"record","name":"R{1}","fields":[\{"name":"a","type":{2},"default":\{\}\},\{"name":"b","type":"R{3}","default":\{\}\}]\}'
				        format: {
						        index.
						        text.
						        (index - 1) } ].
	self should: [ AvroSchema fromString: text ] raise: AvroError
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testDefaults [

	#( #( '"int"' '"1"' ) #( '"int"' '2147483648' ) #( '"string"' 'null' ) #( '"bytes"' '"\u0100"' ) #( '["null","int"]'
	      '"x"' ) #( '{"type":"array","items":"int"}' '[1,"2"]' ) #( '{"type":"fixed","name":"F","size":2}'
	      '"x"' ) #( '{"type":"enum","name":"E","symbols":["X"]}' '"Y"' ) #( '{"type":"string","logicalType":"uuid"}'
	      '"bad"' ) #( '{"type":"int","logicalType":"time-millis"}' '-1' ) ) do: [ :each |
			| text |
			text := '{"type":"record","name":"A","fields":[{"name":"a","type":TYPE,"default":VALUE}]}'
				        copyReplaceAll: 'TYPE'
				        with: each first.
			[
				AvroSchema fromString: (text copyReplaceAll: 'VALUE' with: each second).
				self fail: each second , ' was accepted' ]
				on: AvroSchemaError
				do: [ :error |
						self assert: error place equals: '/fields/0/default'.
						self assert: (error reason beginsWith: 'the default does not fit the type of the field') ] ]
]

{ #category : 'tests - limits' }
AvroSchemaErrorTest >> testDefaultsOfAllFieldsHaveOneLimit [
	"Each of 600 fields repeats a text of 32000 characters that the schema has only once."

	| text |
	text := String streamContents: [ :stream |
			        stream
				        nextPutAll:
					        '{"type":"record","name":"A","fields":[{"name":"b","type":{"type":"record","name":"B","fields":[{"name":"s","type":"string","default":"';
				        nextPutAll: (String new: 32000 withAll: $a);
				        nextPutAll: '"}]}}'.
			        1 to: 600 do: [ :index | stream nextPutAll: (',\{"name":"b{1}","type":"B","default":\{\}\}' format: { index }) ].
			        stream nextPutAll: ']}' ].
	self
		should: [ AvroSchema fromString: text ]
		raise: AvroSchemaError
		whoseDescriptionIncludes: '16 megabytes'
		description: 'the error does not name the limit'
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testDefinitionOfAnotherTextThatDiffers [

	| text parser known |
	text := '["null",{"type":"record","name":"A","fields":[{"name":"a","type":"int","default":1}]}]'.
	parser := AvroSchemaParser new
		          beLenient;
		          acceptSameDefinitions;
		          yourself.
	parser parseString: text.
	known := parser typeNamed: 'A'.
	#( #( '"name":"a"' '"name":"b"' ) #( '"int"' '"long"' ) #( '"int"' '{"type":"int","logicalType":"date"}' )
	   #( ':1' ':2' ) #( ',"default":1' '' ) #( ':1' ':1,"order":"ignore"' ) #( ':1' ':1,"unit":"m"' ) #( '"record"' '"error"' ) )
		do: [ :each |
				[
					parser parseString: (text copyReplaceAll: each first with: each second).
					self fail: each second , ' was accepted' ]
					on: AvroSchemaError
					do: [ :error |
							self assert: error place equals: '/1/name'.
							self assert: error reason equals: '"A" is defined already, and this definition differs' ] ].
	self assert: (parser typeNamed: 'A') identicalTo: known.
	self deny: known isError
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testDefinitionOfAnotherTextTwice [
	"A parser refuses it, unless it was told to accept the same definition. In one text a type is still defined once."

	| text parser |
	text := '{"type":"fixed","name":"A","size":1}'.
	parser := AvroSchemaParser new
		          beLenient;
		          yourself.
	parser parseString: text.
	self should: [ parser parseString: text ] raise: AvroSchemaError.
	parser acceptSameDefinitions.
	self assert: (parser parseString: text) identicalTo: (parser typeNamed: 'A').
	self
		should: [ parser parseString: '[{"type":"fixed","name":"B","size":1},{"type":"fixed","name":"B","size":1}]' ]
		raise: AvroSchemaError
]

{ #category : 'tests - lenient' }
AvroSchemaErrorTest >> testLenientParserAcceptsWhatOldFilesHave [

	| schema |
	schema := AvroSchemaParser new
		          beLenient;
		          parseString:
			          '{"type":"record","name":"my-record","fields":[{"name":"a b","type":{"type":{"type":"int"}},"default":"none"}]}'.
	self assert: schema fullName equals: 'my-record'.
	self assert: (schema decode: #[ 2 ]) asDictionary equals: (OrderedDictionary with: 'a b' -> 1)
]

{ #category : 'tests - lenient' }
AvroSchemaErrorTest >> testLenientParserRemembersWrongDefaults [
	"The schema reads its own data. It cannot read data without the field, and says so."

	| schema empty reasons |
	schema := AvroSchemaParser new
		          beLenient;
		          parseString:
			          '{"type":"record","name":"R","fields":[{"name":"id","type":{"type":"string","logicalType":"uuid"},"default":"bad"}]}'.
	empty := AvroSchema fromString: '{"type":"record","name":"R","fields":[]}'.
	self assert: (schema canRead: schema).
	self deny: (schema canRead: empty).
	reasons := schema incompatibilitiesWith: empty.
	self assert: (reasons collect: [ :each | each kind ]) equals: #( missingDefault ).
	self assert: (reasons first reason includesSubstring: 'bad').
	self should: [ schema newRecord ] raise: AvroError
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testMissingParts [

	self assert: '{"type":"array"}' failsAt: '' because: '"items" is missing'.
	self assert: '{"type":"map"}' failsAt: '' because: '"values" is missing'.
	self assert: '{"type":"record","name":"A"}' failsAt: '' because: '"fields" is missing'.
	self assert: '{"type":"record","fields":[]}' failsAt: '' because: '"name" is missing'.
	self assert: '{"type":"fixed","name":"A"}' failsAt: '' because: '"size" is missing'.
	self assert: '{"type":"enum","name":"A"}' failsAt: '' because: '"symbols" is missing'.
	self assert: '{"type":"record","name":"A","fields":[{"name":"a"}]}' failsAt: '/fields/0' because: '"type" is missing'
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testNames [

	#( '' '1a' 'a-b' 'a b' 'a..b' '.a' 'a.' 'a.1' ) do: [ :each |
			self
				assert: ('{"type":"fixed","name":"NAME","size":1}' copyReplaceAll: 'NAME' with: each)
				failsAt: '/name'
				because:
				('"{1}" is not a valid name: it has letters, digits and underscores, and does not begin with a digit' format: { each }) ].
	self
		assert: '{"type":"record","name":"A","fields":[{"name":"a.b","type":"int"}]}'
		failsAt: '/fields/0/name'
		because: '"a.b" is not a valid name: it has letters, digits and underscores, and does not begin with a digit'.
	self assert: '{"type":"fixed","name":"int","size":1}' failsAt: '/name' because: '"int" is the name of a primitive type'
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testNamesThatComeTwice [

	self
		assert: '[{"type":"fixed","name":"A","size":1},{"type":"fixed","name":"A","size":1}]'
		failsAt: '/1/name'
		because: '"A" is defined already'.
	self
		assert: '{"type":"record","name":"A","fields":[{"name":"a","type":"int"},{"name":"a","type":"int"}]}'
		failsAt: '/fields/1'
		because: 'the record has a field "a" already'.
	self
		assert: '{"type":"record","name":"A","fields":[{"name":"a","type":"int"},{"name":"b","aliases":["a"],"type":"int"}]}'
		failsAt: '/fields/1'
		because: 'the alias "a" is the name or an alias of another field'.
	self
		assert: '[{"type":"fixed","name":"A","aliases":["B"],"size":1},{"type":"fixed","name":"B","size":1}]'
		failsAt: ''
		because: 'the alias "B" of "A" is the name of another type'
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testPartsOfAnotherType [

	self assert: '{"type":"record","name":"A","fields":{}}' failsAt: '/fields' because: 'the fields are an array'.
	self assert: '{"type":"record","name":"A","fields":[3]}' failsAt: '/fields/0' because: 'a field is an object'.
	self assert: '{"type":"record","name":3,"fields":[]}' failsAt: '/name' because: 'the name is a string'.
	self assert: '{"type":"fixed","name":"A","size":-1}' failsAt: '/size' because: 'the size of a fixed is a number of bytes'.
	self assert: '{"type":"fixed","name":"A","size":"1"}' failsAt: '/size' because: 'the size of a fixed is a number of bytes'.
	self
		assert: '{"type":"fixed","name":"A","aliases":"B","size":1}'
		failsAt: '/aliases'
		because: 'the aliases are an array of strings'.
	self
		assert: '{"type":"record","name":"A","fields":[{"name":"a","type":"int","order":"up"}]}'
		failsAt: '/fields/0/order'
		because: 'the order is "ascending", "descending" or "ignore"'
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testSymbols [

	self assert: '{"type":"enum","name":"A","symbols":["X","X"]}' failsAt: '/symbols/1' because: 'the enum has the symbol "X" twice'.
	self assert: '{"type":"enum","name":"A","symbols":[1]}' failsAt: '/symbols/0' because: 'a symbol is a string'.
	self
		assert: '{"type":"enum","name":"A","symbols":["a-b"]}'
		failsAt: '/symbols/0'
		because: '"a-b" is not a valid name: it has letters, digits and underscores, and does not begin with a digit'.
	self
		assert: '{"type":"enum","name":"A","symbols":["X"],"default":"Y"}'
		failsAt: '/default'
		because: 'the default "Y" is not a symbol of the enum'
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testTextThatIsNoJson [

	self should: [ AvroSchema fromString: '{"type":' ] raise: AvroJsonError
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testUnions [

	self assert: '["int",["null"]]' failsAt: '/1' because: 'a union cannot contain another union'.
	self assert: '["int","null","int"]' failsAt: '/2' because: 'the union has "int" twice'.
	self
		assert: '[{"type":"array","items":"int"},{"type":"array","items":"long"}]'
		failsAt: '/1'
		because: 'the union has "array" twice'
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testUnknownType [

	self assert: '"integer"' failsAt: '' because: 'no type has the name "integer" here'.
	self assert: '{"type":"list"}' failsAt: '/type' because: 'no type has the name "list" here'.
	self
		assert:
		'{"type":"record","name":"A","fields":[{"name":"a","type":"B"},{"name":"b","type":{"type":"fixed","name":"B","size":1}}]}'
		failsAt: '/fields/0/type'
		because: 'no type has the name "B" here'
]

{ #category : 'tests' }
AvroSchemaErrorTest >> testValuesThatAreNoSchema [

	self assert: '3' failsAt: '' because: 'a schema is a string, an array or an object, not 3'.
	self assert: '{}' failsAt: '' because: '"type" is missing'.
	self assert: '["int",null]' failsAt: '/1' because: 'a schema is a string, an array or an object, not null'
]
