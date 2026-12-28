"
I check the client of a registry with a real registry and a real broker, and compare it with Confluent's client for Python: each reads the messages of the other. A subclass says which registry it is. They need Docker.

The orders are the same as those in registry/client.py. The first two have the schema registry/schemas/order.avsc, and the last one has order-changed.avsc. Both refer to customer.avsc and money.avsc.

- topic: a name that no other test uses, for the topic and for the subjects.
"
Class {
	#name : 'AvroRealRegistryTestCase',
	#superclass : 'TestCase',
	#instVars : [
		'topic',
		'registry'
	],
	#category : 'Avro-Registry-Checks-Checks',
	#package : 'Avro-Registry-Checks',
	#tag : 'Checks'
}

{ #category : 'testing' }
AvroRealRegistryTestCase class >> isAbstract [

	^ self == AvroRealRegistryTestCase
]

{ #category : 'accessing' }
AvroRealRegistryTestCase class >> realRegistry [
	"The class of the container with the registry."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
AvroRealRegistryTestCase class >> resources [

	^ {
		  self realRegistry.
		  AvroPythonClient }
]

{ #category : 'private' }
AvroRealRegistryTestCase >> assert: aValue isOrder: aDictionary [
	"The record has the fields of the dictionary, and no others."

	self assertCollection: aValue schema fieldNames hasSameElements: aDictionary keys.
	aDictionary keysAndValuesDo: [ :name :expected | self assert: (self plain: (aValue at: name)) equals: expected ]
]

{ #category : 'running' }
AvroRealRegistryTestCase >> changedOrders [
	"The orders as a reader with the changed schema has to see them."

	^ self orders collect: [ :each |
			  | order |
			  order := each value copy.
			  order removeKey: 'weight' ifAbsent: [ ].
			  order at: 'channel' ifAbsentPut: [ 'web' ].
			  each key -> order ]
]

{ #category : 'accessing' }
AvroRealRegistryTestCase >> defaultTimeLimit [

	^ 5 minutes
]

{ #category : 'private' }
AvroRealRegistryTestCase >> lineOf: anItem count: anInteger price: aDictionary [

	^ {
		  ('item' -> anItem).
		  ('count' -> anInteger).
		  ('price' -> aDictionary) } asDictionary
]

{ #category : 'private' }
AvroRealRegistryTestCase >> money: aNumber in: aCurrency [

	^ {
		  ('amount' -> aNumber).
		  ('currency' -> aCurrency) } asDictionary
]

{ #category : 'running' }
AvroRealRegistryTestCase >> orders [
	"The keys and the orders of registry/client.py."

	| tea |
	tea := (Character value: 16r8336) asString.
	^ {
		  ('a' -> {
			   ('id' -> (UUID fromString: '0f8fad5b-d9cb-469f-a165-70867728950e')).
			   ('customer' -> (self
				     person: 'Ana'
				     street: ('Rue de l''{1}glise 5' format: { (Character value: 201) })
				     city: ('Li{1}ge' format: { (Character value: 232) }))).
			   ('placed' -> (DateAndTime fromString: '2026-02-28T23:59:58.123+00:00')).
			   ('delivery' -> (Date year: 2026 month: 3 day: 1)).
			   ('lines' -> {
				    (self lineOf: 'book' count: 2 price: (self money: 12.50s2 in: 'EUR')).
				    (self lineOf: tea count: 1 price: (self money: -0.01s2 in: 'JPY')) }).
			   ('labels' -> {
				    ('gift' -> 'yes').
				    ('paper' -> 'blue') } asDictionary).
			   ('discount' -> (self money: 1.00s2 in: 'EUR')).
			   ('weight' -> 1.5) } asDictionary).
		  ('b' -> {
			   ('id' -> (UUID fromString: '7c9e6679-7425-40de-944b-e07fc1f90ae7')).
			   ('customer' -> (self person: '' street: '' city: nil)).
			   ('placed' -> (DateAndTime fromString: '1969-12-31T23:59:59.999+00:00')).
			   ('delivery' -> nil).
			   ('lines' -> #(  )).
			   ('labels' -> Dictionary new).
			   ('discount' -> 'half price').
			   ('weight' -> -0.25) } asDictionary).
		  ('a' -> {
			   ('id' -> (UUID fromString: '00000000-0000-0000-0000-000000000001')).
			   ('customer' -> (self person: 'Bo' street: 'Main Street' city: 'Oslo')).
			   ('placed' -> (DateAndTime fromString: '2100-01-01T00:00:00+00:00')).
			   ('delivery' -> (Date year: 1960 month: 2 day: 29)).
			   ('lines' -> { (self lineOf: 'sand' count: 5000000000 price: (self money: 9999999.99s2 in: 'EUR')) }).
			   ('labels' -> Dictionary new).
			   ('discount' -> 0.1).
			   ('channel' -> 'shop') } asDictionary) }
]

{ #category : 'private' }
AvroRealRegistryTestCase >> person: aName street: aStreet city: aCity [

	^ {
		  ('name' -> aName).
		  ('address' -> {
			   ('street' -> aStreet).
			   ('city' -> aCity) } asDictionary) } asDictionary
]

{ #category : 'private' }
AvroRealRegistryTestCase >> plain: aValue [
	"Records become dictionaries, so that they can be compared with the orders."

	(aValue isKindOf: AvroRecord) ifTrue: [
		^ (aValue schema fieldNames collect: [ :each | each -> (self plain: (aValue at: each)) ]) asDictionary ].
	aValue isDictionary ifTrue: [ ^ aValue collect: [ :each | self plain: each ] ].
	aValue isArray ifTrue: [ ^ aValue collect: [ :each | self plain: each ] ].
	^ aValue
]

{ #category : 'private' }
AvroRealRegistryTestCase >> readTopic [

	| consumer |
	consumer := KafkaConsumer on: AvroRealBroker current address topics: { topic }.
	^ [
		  consumer
			  keyDecoder: [ :bytes | registry decode: bytes ];
			  upToEnd ] ensure: [ consumer close ]
]

{ #category : 'accessing' }
AvroRealRegistryTestCase >> realRegistry [

	^ self class realRegistry current
]

{ #category : 'private' }
AvroRealRegistryTestCase >> references [
	"The two schemas that the others use, registered under subjects of their own."

	^ #( 'customer' 'money' ) collect: [ :each | (self subjectOf: each) register: (self schemaNamed: each) ]
]

{ #category : 'private' }
AvroRealRegistryTestCase >> schemaNamed: aName [
	"The parser knows the types of the files that it has read before."

	| parser |
	parser := AvroSchemaParser new.
	aName = 'customer' ifFalse: [ parser parseString: (self textOf: 'customer') ].
	(aName beginsWith: 'order') ifTrue: [ parser parseString: (self textOf: 'money') ].
	^ parser parseString: (self textOf: aName)
]

{ #category : 'running' }
AvroRealRegistryTestCase >> setUp [

	super setUp.
	topic := 'orders-' , UUID new asString36.
	registry := self realRegistry newRegistry
]

{ #category : 'private' }
AvroRealRegistryTestCase >> subjectOf: aName [

	^ registry subject: ('{1}-{2}' format: {
				   topic.
				   aName })
]

{ #category : 'tests' }
AvroRealRegistryTestCase >> testCompatibility [

	| subject references |
	references := self references.
	subject := self subjectOf: 'value'.
	self assert: subject compatibilityLevel equals: 'BACKWARD'.
	subject register: (self schemaNamed: 'order') references: references.
	self assertEmpty: (subject incompatibilitiesOf: (self schemaNamed: 'order-changed') references: references).
	self deny: (subject isCompatible: (AvroSchema fromString: '"int"')).
	self
		should: [ subject register: (AvroSchema fromString: '"int"') ]
		raise: AvroRegistryError
		withExceptionDo: [ :error | self assert: error statusCode equals: 409 ].
	subject compatibilityLevel: 'NONE'.
	self assert: subject compatibilityLevel equals: 'NONE'.
	self assert: (subject register: (AvroSchema fromString: '"int"')) version equals: 2
]

{ #category : 'tests' }
AvroRealRegistryTestCase >> testCompatibilityWithAllVersions [
	"The new version fits the second one and not the first."

	| subject next |
	subject := self subjectOf: 'value'.
	#( '[{"name":"n","type":"string"}]' '[]' ) do: [ :fields |
		subject register: (AvroSchema fromString: ('{"type":"record","name":"R","fields":<1s>}' expandMacrosWith: fields)) ].
	next := AvroSchema fromString: '{"type":"record","name":"R","fields":[{"name":"n","type":"int","default":0}]}'.
	self assert: (subject isCompatible: next).
	subject compatibilityLevel: 'BACKWARD_TRANSITIVE'.
	self deny: (subject isCompatible: next).
	self
		should: [ subject register: next ]
		raise: AvroRegistryError
		withExceptionDo: [ :error | self assert: error statusCode equals: 409 ]
]

{ #category : 'tests' }
AvroRealRegistryTestCase >> testPharoReadsPython [

	| records own |
	AvroPythonClient current run: 'write' topic: topic with: self realRegistry.
	records := self readTopic.
	self assert: (records collect: [ :each | each key ] as: Array) equals: #( 'a' 'b' 'a' ).
	records with: self orders do: [ :record :order | self assert: (registry decode: record value) isOrder: order value ].
	own := self schemaNamed: 'order-changed'.
	records
		with: self changedOrders
		do: [ :record :order | self assert: (registry decode: record value as: own) isOrder: order value ]
]

{ #category : 'tests' }
AvroRealRegistryTestCase >> testPythonReadsPharo [

	| producer key versions |
	key := AvroSchema fromString: '"string"'.
	versions := #( 'order' 'order' 'order-changed' ) collect: [ :each |
		            (self subjectOf: 'value') register: (self schemaNamed: each) references: self references ].
	self assert: (versions collect: [ :each | each version ]) equals: #( 1 1 2 ).
	producer := KafkaProducer on: AvroRealBroker current address.
	[
		producer keyEncoder: [ :each | (self subjectOf: 'key') encode: each as: key ].
		self orders with: versions do: [ :order :version |
				producer sendRecord: (KafkaRecord new
						 topic: topic;
						 partition: 0;
						 key: order key;
						 value: (version encode: order value);
						 yourself) ].
		producer flush ] ensure: [ producer close ].
	AvroPythonClient current run: 'read' topic: topic with: self realRegistry
]

{ #category : 'tests' }
AvroRealRegistryTestCase >> testRegistryIsDown [
	"First it accepts a connection and answers nothing, then it is killed and starts again. The same client asks again."

	| id |
	id := ((self subjectOf: 'value') register: (AvroSchema fromString: '"string"')) id.
	registry := self realRegistry newRegistry.
	registry timeout: 1 second.
	self realRegistry signal: 'STOP'.
	[ self should: [ registry schemaAt: id ] raise: AvroRegistryUnavailableError ] ensure: [ self realRegistry signal: 'KILL' ].
	self should: [ registry schemaAt: id ] raise: AvroRegistryUnavailableError.
	self realRegistry waitUntilReady.
	registry timeout: 30 seconds.
	self assert: (registry schemaAt: id) typeName equals: 'string'
]

{ #category : 'tests' }
AvroRealRegistryTestCase >> testSameSchemaAsPython [
	"Pharo prints the schemas with their references so that the registry finds those of Python."

	| numbers |
	AvroPythonClient current run: 'write' topic: topic with: self realRegistry.
	numbers := self readTopic collect: [ :each | (each value copyFrom: 2 to: 5) asInteger ] as: Array.
	#( 'order' 'order' 'order-changed' ) with: numbers do: [ :name :number |
		self assert: ((self subjectOf: 'value') find: (self schemaNamed: name) references: self references) id equals: number ].
	self assert: (self subjectOf: 'value') versions equals: #( 1 2 ).
	self
		assert: ((self subjectOf: 'value') latest references collect: [ :each | each name ] as: Set)
		equals: #( 'shop.Customer' 'shop.Money' ) asSet
]

{ #category : 'tests' }
AvroRealRegistryTestCase >> testTypeInsideAReference [
	"The reference names only the customer, and the schema also uses the address in it. Confluent's registry then writes the address out again."

	| parser invoice known bill address message |
	parser := AvroSchemaParser new.
	parser parseString: (self textOf: 'customer').
	invoice := parser parseString:
		           '{"type":"record","name":"shop.Invoice","fields":[{"name":"customer","type":"Customer"},{"name":"delivery","type":"Address"}]}'.
	known := (self subjectOf: 'customer') register: (self schemaNamed: 'customer').
	bill := (self subjectOf: 'value') register: invoice references: { known }.
	address := {
		           ('street' -> 'Main Street').
		           ('city' -> 'Oslo') } asDictionary.
	message := bill encode: {
			           ('customer' -> (self person: 'Bo' street: 'Quay 1' city: nil)).
			           ('delivery' -> address) } asDictionary.
	{
		registry.
		self realRegistry newRegistry } do: [ :each |
			| subject |
			self assert: (self plain: ((each decode: message) at: 'delivery')) equals: address.
			subject := each subject: bill subject name.
			self assert: subject latest schema equals: invoice.
			self assert: (subject at: 1) schema equals: invoice ]
]

{ #category : 'tests' }
AvroRealRegistryTestCase >> testUnknown [

	self should: [ registry schemaAt: 1000000 ] raise: AvroUnknownSchemaError.
	self
		should: [ (self subjectOf: 'value') latest ]
		raise: AvroRegistryError
		withExceptionDo: [ :error | self assert: error statusCode equals: 404 ].
	self assert: ((self subjectOf: 'value') find: (AvroSchema fromString: '"string"')) isNil
]

{ #category : 'private' }
AvroRealRegistryTestCase >> textOf: aName [

	^ (AvroRepository directory / 'registry' / 'schemas' / (aName , '.avsc')) contents
]
