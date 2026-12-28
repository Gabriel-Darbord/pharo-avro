"
I test the messages that are written under a subject, and how they are read.
"
Class {
	#name : 'AvroRegistryMessageTest',
	#superclass : 'AvroRegistryTestCase',
	#category : 'Avro-Registry-Tests-Registry',
	#package : 'Avro-Registry-Tests',
	#tag : 'Registry'
}

{ #category : 'tests' }
AvroRegistryMessageTest >> testDecodeWithTheSchemaOfTheReader [

	| people message reader |
	people := registry subject: 'people-value'.
	message := people
		           encode: { ('name' -> 'Ada') } asDictionary
		           as: (AvroSchema fromString: '{"type":"record","name":"P","fields":[{"name":"name","type":"string"}]}').
	reader := AvroSchema fromString:
		          '{"type":"record","name":"P","fields":[{"name":"name","type":"string"},{"name":"age","type":"int","default":36}]}'.
	self assert: ((registry decode: message as: reader) at: 'age') equals: 36
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testEncodeWithASchema [

	| people message |
	people := registry subject: 'people-value'.
	message := people encode: 'Ada' as: (AvroSchema fromString: '"string"').
	self assert: message equals: #[ 0 0 0 0 1 6 65 100 97 ].
	people encode: 'Grace' as: (AvroSchema fromString: '"string"').
	self assert: fake requestLines equals: #( 'POST /subjects/people-value/versions' ).
	self assert: (registry decode: message) equals: 'Ada'.
	self assert: (self newRegistry decode: message) equals: 'Ada'
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testEncodeWithTheLatestVersion [

	| people |
	people := registry subject: 'people-value'.
	people register: (AvroSchema fromString: '"int"').
	self assert: (people encode: 1) equals: #[ 0 0 0 0 1 2 ].
	(self newRegistry subject: 'people-value') register: (AvroSchema fromString: '"string"').
	self assert: (people encode: 1) equals: #[ 0 0 0 0 1 2 ].
	self assert: (fake requestLines count: [ :each | each endsWith: 'latest' ]) equals: 1.
	registry forgetSubjects.
	self assert: (people encode: 'Ada') equals: #[ 0 0 0 0 2 6 65 100 97 ]
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testManyProcessesAskOnce [

	| message done values |
	message := (self newRegistry subject: 'people-value') encode: 'Ada' as: (AvroSchema fromString: '"string"').
	fake handler: [ :request |
			100 milliSeconds wait.
			nil ].
	done := Semaphore new.
	values := (1 to: 20) collect: [ :each | nil ].
	1 to: 20 do: [ :index | [ [ values at: index put: (registry decode: message) ] ensure: [ done signal ] ] fork ].
	20 timesRepeat: [ done wait: 5 seconds ].
	self assert: values asSet asArray equals: #( 'Ada' ).
	self assert: (fake requestLines count: [ :each | each = 'GET /schemas/ids/1' ]) equals: 1
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testObjects [

	| mapper message person read |
	mapper := AvroMapper on:
		          (AvroSchema fromString: '{"type":"record","name":"AvroSamplePerson","fields":[{"name":"fullName","type":"string"}]}').
	mapper mapClass: AvroSamplePerson.
	person := AvroSamplePerson new
		          fullName: 'Ada';
		          yourself.
	message := (registry subject: 'people-value') encode: person mapper: mapper.
	self assert: message equals: #[ 0 0 0 0 1 6 65 100 97 ].
	read := registry decode: message mapper: mapper.
	self assert: read class equals: AvroSamplePerson.
	self assert: read fullName equals: 'Ada'
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testReferences [

	| address people message registered |
	address := (registry subject: 'address') register: self addressSchema.
	people := registry subject: 'people-value'.
	registered := people register: self personSchema references: { address }.
	message := registered encode: self person.
	self assert: (people encode: self person as: self personSchema) equals: message.
	self assert: (((self newRegistry decode: message) at: 'home') at: 'city') equals: 'London'
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testRegistryThatIsDownIsAskedAgain [

	| message |
	message := (self newRegistry subject: 'people-value') encode: 'Ada' as: (AvroSchema fromString: '"string"').
	fake handler: [ :request | ZnResponse serverError: 'broken' ].
	2 timesRepeat: [ self should: [ registry decode: message ] raise: AvroRegistryUnavailableError ].
	fake handler: nil.
	self assert: (registry decode: message) equals: 'Ada'
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testSchemaThatChangedBetweenTwoMessages [

	| people old new |
	people := registry subject: 'people-value'.
	old := people encode: 1 as: (AvroSchema fromString: '"int"').
	new := people encode: 'one' as: (AvroSchema fromString: '"string"').
	self assert: (registry decode: old) equals: 1.
	self assert: (registry decode: new) equals: 'one'
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testSingleObjectOfAnUnknownSchema [
	"A registry knows no fingerprints."

	| message |
	message := (AvroSchema fromString: '"int"') encodeMessage: 1.
	self should: [ registry decode: message ] raise: AvroUnknownSchemaError.
	self assertEmpty: fake requests
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testUselessNumberIsNotKept [

	| subject schema |
	subject := registry subject: 'price'.
	schema := AvroSchema fromString: '"int"'.
	{ nil. '1'. -1. 16r100000000. true } do: [ :each |
			self answerOnce: { ('id' -> each) } asDictionary.
			self should: [ subject encode: 4 as: schema ] raise: AvroRegistryError ].
	self assert: (subject encode: 4 as: schema) equals: #[ 0 0 0 0 1 8 ]
]

{ #category : 'tests' }
AvroRegistryMessageTest >> testWithoutRegistration [

	| people schema error |
	registry registersSchemas: false.
	people := registry subject: 'people-value'.
	schema := AvroSchema fromString: '"string"'.
	error := self error: AvroRegistryError from: [ people encode: 'Ada' as: schema ].
	self assert: (error messageText includesSubstring: 'people-value').
	self assert: fake requestLines equals: #( 'POST /subjects/people-value' ).
	(self newRegistry subject: 'people-value') register: schema.
	self assert: (people encode: 'Ada' as: schema) equals: #[ 0 0 0 0 1 6 65 100 97 ]
]
