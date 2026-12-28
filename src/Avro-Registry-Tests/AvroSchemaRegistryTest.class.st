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

{ #category : 'helpers' }
AvroSchemaRegistryTest >> customerSchema [

	^ AvroSchema fromString:
		  '{"type":"record","name":"Customer","namespace":"shop","fields":[{"name":"address","type":{"type":"record","name":"Address","fields":[{"name":"city","type":"string"}]}}]}'
]

{ #category : 'helpers' }
AvroSchemaRegistryTest >> expandedOrderText [

	^ '{"type":"record","name":"Order","namespace":"shop","fields":[{"name":"customer","type":"Customer"},{"name":"delivery","type":{"type":"record","name":"Address","fields":[{"name":"city","type":"string"}]}}]}'
]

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
AvroSchemaRegistryTest >> testCompatibilityWithAllVersions [

	| subject next |
	subject := registry subject: 'record'.
	subject register: (AvroSchema fromString: '{"type":"record","name":"R","fields":[{"name":"n","type":"string"}]}').
	subject register: (AvroSchema fromString: '{"type":"record","name":"R","fields":[]}').
	next := AvroSchema fromString: '{"type":"record","name":"R","fields":[{"name":"n","type":"int","default":0}]}'.
	self assert: (subject isCompatible: next).
	subject compatibilityLevel: 'BACKWARD_TRANSITIVE'.
	self deny: (subject isCompatible: next)
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testCompatibilityWithoutTheRequestForAllVersions [
	"Karapace."

	| subject |
	fake handler: [ :request |
			(request uri segments last = 'versions' and: [ request uri segments first = 'compatibility' ]) ifTrue: [
				ZnResponse notFound: request uri ] ].
	subject := registry subject: 'number'.
	self assert: (subject isCompatible: (AvroSchema fromString: '"int"')).
	subject register: (AvroSchema fromString: '"int"').
	self deny: (subject isCompatible: (AvroSchema fromString: '"string"')).
	self assert: fake requestLines last equals: 'POST /compatibility/subjects/number/versions/latest?verbose=true'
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
AvroSchemaRegistryTest >> testManyProcessesAskForAVersionOnce [

	| registered done versions |
	fake tellsVersion: false.
	registered := (registry subject: 'price') register: (AvroSchema fromString: '"int"').
	fake handler: [ :request |
			100 milliSeconds wait.
			nil ].
	done := Semaphore new.
	versions := Array new: 8.
	1 to: 8 do: [ :index | [ [ versions at: index put: registered version ] ensure: [ done signal ] ] fork ].
	8 timesRepeat: [ done wait: 5 seconds ].
	self assert: versions equals: (Array new: 8 withAll: 1).
	self assert: (fake requestLines count: [ :each | each = 'POST /subjects/price' ]) equals: 1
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
AvroSchemaRegistryTest >> testReferenceThatDiffers [
	"The registry would keep its own type, and I would write the one of the schema."

	| point error subject dated |
	point := (registry subject: 'point') register: (AvroSchema fromString: (self point: 'x' and: 'y')).
	subject := registry subject: 'place'.
	error := self
		         error: AvroRegistryError
		         from: [ subject register: (self placeWith: (self point: 'y' and: 'x')) references: { point } ].
	self assert: (error messageText includesSubstring: 'Point').
	self assert: (error messageText includesSubstring: 'version 1').
	self assert: (subject register: (self placeWith: (self point: 'x' and: 'y')) references: { point }) version equals: 1.
	dated := (self point: 'x' and: 'y') copyReplaceAll: '"type":"int"' with: '"type":{"type":"int","logicalType":"date"}'.
	self error: AvroRegistryError from: [ subject find: (self placeWith: dated) references: { point asReference } ]
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testReferenceWithOtherDocumentation [
	"The bytes are the same."

	| point documented |
	point := (registry subject: 'point') register: (AvroSchema fromString: (self point: 'x' and: 'y')).
	documented := (self point: 'x' and: 'y') copyReplaceAll: '"name":"Point"' with: '"name":"Point","doc":"On a map"'.
	self assert: ((registry subject: 'place') register: (self placeWith: documented) references: { point }) version equals: 1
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
AvroSchemaRegistryTest >> testSubjectThatWasDeletedForEver [
	"Its versions can have other schemas now."

	| point place id |
	point := registry subject: 'point'.
	point register: (AvroSchema fromString: (self point: 'x' and: 'y')).
	self assert: (point at: 1) schema fieldNames equals: #( 'x' 'y' ).
	fake removeSubject: 'point'.
	place := self newRegistry subject: 'place'.
	id := (place
		       register: (self placeWith: (self point: 'y' and: 'x'))
		       references: { ((place registry subject: 'point') register: (AvroSchema fromString: (self point: 'y' and: 'x'))) }) id.
	registry forgetSubjects.
	self assert: (registry schemaAt: id) equals: (self placeWith: (self point: 'y' and: 'x')).
	self assert: (point at: 1) schema fieldNames equals: #( 'y' 'x' )
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testTypeInsideAReference [
	"Confluent's registry keeps a text in which that type is defined again."

	| schema |
	fake add: { ('schema' -> self customerSchema jsonString) } asDictionary under: 'customer'.
	fake
		add: {
				('schema' -> self expandedOrderText).
				('references' -> { (AvroSchemaReference name: 'shop.Customer' subject: 'customer' version: 1) asJson }) } asDictionary
		under: 'order'.
	schema := registry schemaAt: 2.
	self assert: (schema fieldNamed: 'delivery') type identicalTo: (schema typeNamed: 'shop.Address').
	self assert: (registry subject: 'order') latest schema fieldNames equals: #( 'customer' 'delivery' )
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testTypeInsideAReferenceAndInAnother [
	"The text of the second reference defines the type of the first one again."

	| schema |
	fake add: { ('schema' -> '{"type":"fixed","name":"Id","size":2}') } asDictionary under: 'id'.
	fake
		add: { ('schema' -> '{"type":"record","name":"Item","fields":[{"name":"id","type":{"type":"fixed","name":"Id","size":2}}]}') }
				asDictionary
		under: 'item'.
	fake
		add: {
				('schema' -> '["Id","Item"]').
				('references' -> {
					 (AvroSchemaReference name: 'Id' subject: 'id' version: 1) asJson.
					 (AvroSchemaReference name: 'Item' subject: 'item' version: 1) asJson }) } asDictionary
		under: 'both'.
	schema := registry schemaAt: 3.
	self assert: (schema branches last fieldNamed: 'id') type identicalTo: schema branches first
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
AvroSchemaRegistryTest >> testUselessReferenceIsNotKept [

	| point id |
	point := (registry subject: 'point') register: (AvroSchema fromString: (self point: 'x' and: 'y')).
	id := ((registry subject: 'place') register: (self placeWith: (self point: 'x' and: 'y')) references: { point }) id.
	registry := self newRegistry.
	{
		Dictionary new.
		{ ('schema' -> 7) } asDictionary.
		{ ('schema' -> '"no type"') } asDictionary.
		{
			('schema' -> '"int"').
			('references' -> { 7 }) } asDictionary } do: [ :each |
			fake handler: [ :request | request uri segments first = 'subjects' ifTrue: [ fake json: each ] ].
			self should: [ registry schemaAt: id ] raise: AvroError ].
	fake handler: nil.
	self assert: (registry schemaAt: id) equals: (self placeWith: (self point: 'x' and: 'y'))
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testUselessVersionIsNotKept [

	| subject |
	subject := registry subject: 'price'.
	subject register: (AvroSchema fromString: '"int"').
	{
		Dictionary new.
		#(  ).
		{
			('id' -> nil).
			('version' -> 1).
			('schema' -> '"int"') } asDictionary.
		{
			('id' -> 1).
			('version' -> 1).
			('schema' -> '"in') } asDictionary } do: [ :each |
			self answerOnce: each.
			self should: [ subject at: 1 ] raise: AvroError ].
	self assert: (subject at: 1) schema typeName equals: 'int'
]

{ #category : 'tests' }
AvroSchemaRegistryTest >> testVersionOfADeletedSchema [

	| registered |
	fake tellsVersion: false.
	registered := (registry subject: 'price') register: (AvroSchema fromString: '"int"').
	fake removeSubject: 'price'.
	self assert: ((self error: AvroRegistryError from: [ registered version ]) messageText includesSubstring: 'price')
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
