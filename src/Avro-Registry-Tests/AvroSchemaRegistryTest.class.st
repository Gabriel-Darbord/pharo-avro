"
I test what the client asks a registry: schemas by number and by version, registration, references and compatibility.
"
Class {
	#name : 'AvroSchemaRegistryTest',
	#superclass : 'AvroRegistryTestCase',
	#category : 'Avro-Registry-Tests-Registry',
	#package : 'Avro-Registry-Tests',
	#tag : 'Registry'
}

{ #category : 'tests' }
AvroSchemaRegistryTest >> testCompatibility [

	| subject next |
	subject := registry subject: 'address'.
	next := AvroSchema fromString: '{"type":"record","name":"Address","namespace":"shop","fields":[{"name":"zip","type":"int"}]}'.
	self assert: (subject isCompatible: next).
	subject register: self addressSchema.
	self deny: (subject isCompatible: next).
	self assert: (subject incompatibilitiesOf: next) size equals: 1.
	self assert: ((subject incompatibilitiesOf: next) first includesSubstring: 'zip').
	self assertEmpty: (subject incompatibilitiesOf: self addressSchema)
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testCompatibilityLevel [

	| subject |
	subject := registry subject: 'address'.
	self assert: registry compatibilityLevel equals: 'BACKWARD'.
	self assert: subject compatibilityLevel equals: 'BACKWARD'.
	registry compatibilityLevel: 'FULL'.
	self assert: subject compatibilityLevel equals: 'FULL'.
	subject register: self addressSchema.
	subject compatibilityLevel: 'NONE'.
	self assert: subject compatibilityLevel equals: 'NONE'.
	self assert: registry compatibilityLevel equals: 'FULL'
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testCompatibilityWithAMissingReference [
	"A missing reference is an error, and no sign that the subject is new."

	| reference |
	reference := AvroSchemaReference name: 'shop.Address' subject: 'address' version: 1.
	self
		should: [ (registry subject: 'person') incompatibilitiesOf: self personSchema references: { reference } ]
		raise: AvroRegistryError
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testInvalidNameIsAccepted [
	"Other programs are less strict, and the messages are there."

	fake
		add: { ('schema' -> '{"type":"record","name":"a-b","fields":[{"name":"x","type":"int","default":"no"}]}') } asDictionary
		under: 'strange'.
	self assert: (registry schemaAt: 1) fullName equals: 'a-b'
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testMissingSubjectAndVersion [

	| subject error |
	subject := registry subject: 'number'.
	error := self error: AvroRegistryError from: [ subject latest ].
	self assert: error errorCode equals: 40401.
	self assert: error statusCode equals: 404.
	subject register: (AvroSchema fromString: '"int"').
	self assert: (self error: AvroRegistryError from: [ subject at: 5 ]) errorCode equals: 40402
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testReferenceNeedsAName [

	| registered |
	registered := (registry subject: 'text') register: (AvroSchema fromString: '"string"').
	self assert: ((self error: AvroRegistryError from: [ registered asReference ]) messageText includesSubstring: 'text')
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testReferences [

	| address person body |
	address := (registry subject: 'address') register: self addressSchema.
	person := (registry subject: 'person') register: self personSchema references: { address }.
	self assert: person references equals: { (AvroSchemaReference name: 'shop.Address' subject: 'address' version: 1) }.
	body := fake jsonOf: fake requests last.
	self assert: (body at: 'references') first equals: address asReference asJson.
	self
		assert: ((((AvroJsonReader parse: (body at: 'schema')) at: 'fields') collect: [ :each | each at: 'type' ]) copyFrom: 2 to: 4)
		equals: #( 'shop.Address' #( 'null' 'shop.Address' ) 'shop.Kind' ).
	self assert: (self newRegistry schemaAt: person id) equals: self personSchema.
	self assert: ((registry subject: 'person') find: self personSchema references: { address asReference }) id equals: person id
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testReferencesInACircleEnd [
	"No registry has them, but a damaged one must not stop the image."

	fake
		add: {
				('schema' -> '{"type":"record","name":"A","fields":[{"name":"b","type":"B"}]}').
				('references' -> { (AvroSchemaReference name: 'B' subject: 'b' version: 1) asJson }) } asDictionary
		under: 'a'.
	fake
		add: {
				('schema' -> '{"type":"record","name":"B","fields":[{"name":"a","type":"A"}]}').
				('references' -> { (AvroSchemaReference name: 'A' subject: 'a' version: 1) asJson }) } asDictionary
		under: 'b'.
	self should: [ registry schemaAt: 1 ] raise: AvroSchemaError
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testReferencesOfReferences [
	"The type that two others use is read once."

	| schema |
	fake add: { ('schema' -> '{"type":"fixed","name":"C","size":2}') } asDictionary under: 'c'.
	#( 'A' 'B' ) do: [ :each |
			fake
				add: {
						('schema' -> ('{"type":"record","name":"<1s>","fields":[{"name":"c","type":"C"}]}' expandMacrosWith: each)).
						('references' -> { (AvroSchemaReference name: 'C' subject: 'c' version: 1) asJson }) } asDictionary
				under: each ].
	fake
		add: {
				('schema' -> '["A","B"]').
				('references' -> (#( 'A' 'B' ) collect: [ :each | (AvroSchemaReference name: each subject: each version: 1) asJson ])) }
				asDictionary
		under: 'both'.
	schema := registry schemaAt: 4.
	self assert: (schema branches collect: [ :each | each fullName ]) equals: #( 'A' 'B' ).
	self assert: (fake requestLines count: [ :each | each beginsWith: 'GET /subjects/c/' ]) equals: 1
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testRegisterAndFind [

	| subject schema registered |
	subject := registry subject: 'shop/address'.
	schema := self addressSchema.
	self assert: (subject find: schema) isNil.
	registered := subject register: schema.
	self assert: registered id equals: 1.
	self assert: registered version equals: 1.
	self assert: registered schema identicalTo: schema.
	self assert: registered subject name equals: 'shop/address'.
	self assert: (subject register: schema) id equals: 1.
	self assert: (subject find: schema) version equals: 1.
	self assert: subject versions equals: #( 1 ).
	self assert: (registry subjects collect: [ :each | each name ]) equals: #( 'shop/address' ).
	self assert: fake requestLines first equals: 'POST /subjects/shop%2Faddress'
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testRegistryThatDoesNotTellTheVersion [
	"Karapace."

	| registered |
	fake tellsVersion: false.
	registered := (registry subject: 'address') register: self addressSchema.
	self assert: fake requests size equals: 1.
	self assert: registered version equals: 1.
	self assert: registered asReference version equals: 1.
	self assert: fake requestLines equals: #( 'POST /subjects/address/versions' 'POST /subjects/address' )
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testSchemaByNumberIsAskedOnce [

	| schema |
	fake add: { ('schema' -> '{"type":"array","items":"long"}') } asDictionary under: 'numbers'.
	schema := registry schemaAt: 1.
	self assert: schema equals: (AvroSchema fromString: '{"type":"array","items":"long"}').
	self assert: (registry schemaAt: 1) identicalTo: schema.
	self assert: fake requestLines equals: #( 'GET /schemas/ids/1' )
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testSchemaOfAnotherFormat [

	| error |
	fake
		add: {
				('schemaType' -> 'PROTOBUF').
				('schema' -> 'message A {}') } asDictionary
		under: 'other'.
	error := self error: AvroRegistryError from: [ registry schemaAt: 1 ].
	self assert: (error messageText includesSubstring: 'PROTOBUF')
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testUnknownNumber [
	"The registry can have it later, so I ask again."

	| error |
	error := self error: AvroUnknownSchemaError from: [ registry schemaAt: 7 ].
	self assert: error key equals: 7.
	self assert: (error messageText includesSubstring: '7').
	self error: AvroUnknownSchemaError from: [ registry schemaAt: 7 ].
	self assert: fake requestLines size equals: 2
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testVersions [

	| subject int long first |
	subject := registry subject: 'number'.
	int := AvroSchema fromString: '"int"'.
	long := AvroSchema fromString: '"long"'.
	subject register: int.
	subject register: long.
	self assert: subject latest schema equals: long.
	self assert: subject latest version equals: 2.
	first := subject at: 1.
	self assert: first schema equals: int.
	self assert: (subject at: 1) identicalTo: first.
	self assert: (fake requestLines count: [ :each | each beginsWith: 'GET /subjects/number/versions/1' ]) equals: 1.
	self assert: (registry schemaAt: 1) identicalTo: first schema.
	fake requestLines do: [ :each | self deny: (each beginsWith: 'GET /schemas') ]
]
