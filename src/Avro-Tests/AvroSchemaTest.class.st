"
I test what a schema says about itself: its types, names and defaults, its text, its canonical form and its fingerprints.
"
Class {
	#name : 'AvroSchemaTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Schemas',
	#package : 'Avro-Tests',
	#tag : 'Schemas'
}

{ #category : 'helpers' }
AvroSchemaTest >> assert: aString printsAs: anotherString [

	| schema |
	schema := self schema: aString.
	self assert: schema jsonString equals: anotherString.
	self assert: (self schema: schema jsonString) equals: schema
]

{ #category : 'helpers' }
AvroSchemaTest >> schema: aString [

	^ AvroSchema fromString: aString
]

{ #category : 'tests - names' }
AvroSchemaTest >> testAliasesAreFullNames [

	| schema |
	schema := self schema: '{"type":"fixed","name":"a.b.C","aliases":["D","x.y.E"],"size":1}'.
	self assert: schema aliases equals: #( 'a.b.D' 'x.y.E' ).
	self assert: (schema asJson at: 'aliases') equals: #( 'D' 'x.y.E' )
]

{ #category : 'tests - types' }
AvroSchemaTest >> testArrayAndMap [

	self assert: (self schema: '{"type":"array","items":"int"}') items typeName equals: 'int'.
	self assert: (self schema: '{"type":"map","values":"int"}') values typeName equals: 'int'
]

{ #category : 'tests - defaults' }
AvroSchemaTest >> testDefaultIsANewValueEachTime [

	| field |
	field := (self schema: '{"type":"record","name":"A","fields":[{"name":"a","type":{"type":"map","values":"int"},"default":{}}]}')
		         fieldNamed: 'a'.
	field defaultValue at: 'k' put: 1.
	self assertEmpty: field defaultValue
]

{ #category : 'tests - defaults' }
AvroSchemaTest >> testDefaultOfARecordLeavesOutFieldsWithADefault [

	| schema value |
	schema := self schema:
		          '{"type":"record","name":"A","fields":[{"name":"b","type":{"type":"record","name":"B","fields":[{"name":"x","type":"int"},{"name":"y","type":"int","default":2}]},"default":{"x":1}}]}'.
	value := schema newRecord at: 'b'.
	self assert: value values equals: #( 1 2 )
]

{ #category : 'tests - defaults' }
AvroSchemaTest >> testDefaultOfAUnionMayHaveAnyOfItsTypes [
	"Since version 1.12. Before, it had to be a value of the first type."

	self
		assert:
			((self schema: '{"type":"record","name":"A","fields":[{"name":"a","type":["null","string"],"default":"x"}]}') fieldNamed: 'a')
				defaultValue
		equals: 'x'
]

{ #category : 'tests - defaults' }
AvroSchemaTest >> testDefaultsAreValuesOfTheirType [

	| schema |
	schema := self schema: '{"type":"record","name":"A","fields":[
{"name":"a","type":"double","default":1},
{"name":"b","type":"bytes","default":"\u00ff"},
{"name":"c","type":["null","int"],"default":null},
{"name":"d","type":["int","null"],"default":4},
{"name":"e","type":{"type":"map","values":"long"},"default":{"k":5}},
{"name":"f","type":{"type":"enum","name":"E","symbols":["X","Y"]},"default":"Y"},
{"name":"g","type":{"type":"array","items":"string"},"default":["z"]}]}'.
	self assert: (schema fields collect: [ :each | each defaultValue ]) equals: {
			1.0.
			#[ 255 ].
			nil.
			4.
			(Dictionary with: 'k' -> 5).
			#Y.
			#( 'z' ) }
]

{ #category : 'tests - names' }
AvroSchemaTest >> testEmptyNamespace [
	"The type inside has no namespace, and the text has to say so."

	self
		assert:
		'{"type":"record","name":"x.A","fields":[{"name":"b","type":{"type":"fixed","name":"B","namespace":"","size":1}},{"name":"c","type":"B"}]}'
		printsAs:
		'{"type":"record","name":"A","namespace":"x","fields":[{"name":"b","type":{"type":"fixed","name":"B","namespace":"","size":1}},{"name":"c","type":"B"}]}'
]

{ #category : 'tests - types' }
AvroSchemaTest >> testEnum [

	| schema |
	schema := self schema: '{"type":"enum","name":"Suit","symbols":["HEARTS","SPADES"],"default":"SPADES"}'.
	self assert: schema symbols equals: #( #HEARTS #SPADES ).
	self assert: schema default equals: #SPADES
]

{ #category : 'tests - text' }
AvroSchemaTest >> testEquality [

	| one other |
	one := self schema: '{"type":"fixed","name":"A","size":1}'.
	other := self schema: '{"type":"fixed","name":"A","doc":"One","size":1}'.
	self assert: one equals: (self schema: '{ "name":"A","type":"fixed","size":1 }').
	self deny: one equals: other.
	self assert: (one hasSameCanonicalFormAs: other)
]

{ #category : 'tests - types' }
AvroSchemaTest >> testErrorIsARecord [

	| schema |
	schema := self schema: '{"type":"error","name":"NotFound","fields":[]}'.
	self assert: schema isRecord.
	self assert: schema jsonString equals: '{"type":"error","name":"NotFound","fields":[]}'.
	self assert: schema canonicalForm equals: '{"name":"NotFound","type":"record","fields":[]}'
]

{ #category : 'tests - fingerprints' }
AvroSchemaTest >> testFingerprints [

	| schema |
	schema := self schema: '"int"'.
	self assert: schema fingerprint equals: 8247732601305521295.
	self assert: schema fingerprintBytes hex equals: '8f5c393f1ad57572'.
	self assert: schema md5Fingerprint hex equals: 'ef524ea1b91e73173d938ade36c1db32'.
	self assert: schema sha256Fingerprint hex equals: '3f2b87a9fe7cc9b13835598c3981cd45e3e355309e5090aa0933d7becb6fba45'
]

{ #category : 'tests - types' }
AvroSchemaTest >> testFixed [

	self assert: (self schema: '{"type":"fixed","name":"Hash","size":16}') size equals: 16
]

{ #category : 'tests - text' }
AvroSchemaTest >> testFromJson [

	self
		assert: (AvroSchema fromJson: {
					 ('type' -> 'array').
					 ('items' -> 'int') } asDictionary)
		equals: (self schema: '{"type":"array","items":"int"}')
]

{ #category : 'tests - names' }
AvroSchemaTest >> testFullNameIgnoresTheNamespaceAttribute [

	| schema |
	schema := self schema: '{"type":"fixed","name":"a.b.C","namespace":"x","size":1}'.
	self assert: schema fullName equals: 'a.b.C'.
	self assert: schema name equals: 'C'.
	self assert: schema namespace equals: 'a.b'
]

{ #category : 'tests - names' }
AvroSchemaTest >> testNamespaceIsTakenFromTheRecordAround [

	| schema |
	schema := self schema:
		          '{"type":"record","name":"A","namespace":"x.y","fields":[{"name":"b","type":{"type":"fixed","name":"B","size":1}},{"name":"c","type":{"type":"fixed","name":"z.C","size":1}},{"name":"d","type":"B"},{"name":"e","type":"z.C"}]}'.
	self assert: (schema fields collect: [ :each | each type fullName ]) equals: #( 'x.y.B' 'z.C' 'x.y.B' 'z.C' )
]

{ #category : 'tests - text' }
AvroSchemaTest >> testPrettyText [

	| schema |
	schema := self schema: '{"type":"array","items":"int"}'.
	self assert: schema prettyJsonString equals: (String lf join: #( '{' '  "type": "array",' '  "items": "int"' '}' ))
]

{ #category : 'tests - types' }
AvroSchemaTest >> testPrimitiveTypes [

	#( 'null' 'boolean' 'int' 'long' 'float' 'double' 'bytes' 'string' ) do: [ :each |
			self assert: (self schema: ('"{1}"' format: { each })) typeName equals: each.
			self assert: ('{"type":"{1}"}' copyReplaceAll: '{1}' with: each) printsAs: ('"{1}"' format: { each }) ]
]

{ #category : 'tests - types' }
AvroSchemaTest >> testRecord [

	| schema field |
	schema := self schema:
		          '{"type":"record","name":"Point","doc":"A place","fields":[{"name":"x","type":"int","doc":"To the right","default":3,"order":"ignore","aliases":["left"],"unit":"m"}]}'.
	self assert: schema doc equals: 'A place'.
	self assert: schema fieldNames equals: #( 'x' ).
	field := schema fieldNamed: 'x'.
	self assert: field doc equals: 'To the right'.
	self assert: field default equals: 3.
	self assert: field order equals: 'ignore'.
	self assert: field aliases equals: #( 'left' ).
	self assert: field attributes equals: (OrderedDictionary with: 'unit' -> 'm').
	self assert: (schema fieldNamed: 'y') isNil
]

{ #category : 'tests - types' }
AvroSchemaTest >> testSameDefinitionInAnotherText [
	"The type of the first text stays the only one. It contains itself, and so does its second definition."

	| parser node pair |
	parser := AvroSchemaParser new
		          acceptSameDefinitions;
		          yourself.
	parser parseString:
		'{"type":"array","items":{"type":"record","name":"x.Node","aliases":["Old"],"fields":[{"name":"next","type":["null","Node"],"default":null},{"name":"price","type":{"type":"bytes","logicalType":"decimal","precision":4,"scale":2}},{"name":"id","type":{"type":"fixed","name":"Id","size":4}}]}}'.
	node := parser typeNamed: 'x.Node'.
	pair := parser parseString:
		        '{"type":"record","name":"Pair","namespace":"x","fields":[{"name":"a","type":"Node"},{"name":"b","type":{"type":"record","name":"Node","doc":"A list","aliases":["Old"],"fields":[{"name":"next","aliases":["tail"],"type":["null","x.Node"],"default":null},{"name":"price","doc":"In euros","type":{"scale":2,"type":"bytes","precision":4,"logicalType":"decimal"}},{"name":"id","type":{"type":"fixed","name":"Id","size":4}}]}},{"name":"c","type":"Node"}]}'.
	pair fields do: [ :each | self assert: each type identicalTo: node ].
	self assert: (parser typeNamed: 'x.Node') identicalTo: node
]

{ #category : 'tests - names' }
AvroSchemaTest >> testSameNameInTwoNamespaces [

	| schema |
	schema := self schema:
		          '{"type":"record","name":"x.A","fields":[{"name":"b","type":{"type":"fixed","name":"B","namespace":"","size":1}},{"name":"c","type":{"type":"fixed","name":"B","size":2}},{"name":"d","type":"B"},{"name":"e","type":".B"}]}'.
	self assert: (schema fields collect: [ :each | each type size ]) equals: #( 1 2 2 1 ).
	self assert: ((self schema: schema jsonString) fields collect: [ :each | each type size ]) equals: #( 1 2 2 1 )
]

{ #category : 'tests - types' }
AvroSchemaTest >> testSchemaThatContainsItself [

	| schema |
	schema := self schema: '{"type":"record","name":"Node","fields":[{"name":"next","type":["null","Node"]}]}'.
	self assert: (schema fieldNamed: 'next') type branches second identicalTo: schema.
	self assert: (self schema: schema jsonString) equals: schema
]

{ #category : 'tests - text' }
AvroSchemaTest >> testTextKeepsWhatTheTypeDoesNotDefine [

	self
		assert: '{"unit":{"name":"metre"}, "type":"int", "logicalType":"unknown"}'
		printsAs: '{"type":"int","unit":{"name":"metre"},"logicalType":"unknown"}'
]

{ #category : 'tests - navigation' }
AvroSchemaTest >> testTypeNamed [

	| schema |
	schema := self schema: '{"type":"map","values":["null",{"type":"fixed","name":"x.A","size":1}]}'.
	self assert: (schema typeNamed: 'x.A') size equals: 1.
	self assert: (schema typeNamed: 'A') isNil
]

{ #category : 'tests - types' }
AvroSchemaTest >> testTypesOfATextWithAnErrorAreForgotten [

	| parser |
	parser := AvroSchemaParser new.
	self should: [ parser parseString: '[{"type":"fixed","name":"A","size":1},"B"]' ] raise: AvroSchemaError.
	self assert: (parser typeNamed: 'A') isNil
]

{ #category : 'tests - types' }
AvroSchemaTest >> testTypesOfAnotherText [

	| parser |
	parser := AvroSchemaParser new.
	parser parseString: '{"type":"enum","name":"org.cards.Suit","symbols":["HEARTS"]}'.
	self assert: (parser parseString: '{"type":"array","items":"org.cards.Suit"}') items symbols equals: #( #HEARTS ).
	self assert: (parser typeNamed: 'org.cards.Suit') symbols equals: #( #HEARTS )
]

{ #category : 'tests - types' }
AvroSchemaTest >> testUnion [

	| schema |
	schema := self schema: '["null","int"]'.
	self assert: schema isUnion.
	self assert: (schema branches collect: [ :each | each typeName ]) equals: #( 'null' 'int' )
]
